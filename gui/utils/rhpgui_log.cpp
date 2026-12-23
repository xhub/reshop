#include "rhpgui_log.hpp"

#include <cstdio>
#include <iterator>

#include "../data/IconsFontAwesome4.h"

// Indexed by LogLevelGui
static const struct {
   const char *label;
   const char *prefix;
   ImU32 color;
} levels[] = {
   { ICON_FA_BUG " Debug",                  "[DEBUG] ", IM_COL32(0x55, 0x55, 0xff, 0xff) },
   { ICON_FA_INFO " Info",                  "[INFO ] ", IM_COL32(0x55, 0xff, 0x55, 0xff) },
   { ICON_FA_EXCLAMATION_TRIANGLE " Warn",  "[WARN ] ", IM_COL32(0xff, 0xff, 0x55, 0xff) },
   { ICON_FA_BOMB " Error",                 "[ERROR] ", IM_COL32(0xff, 0x55, 0x55, 0xff) },
};

static_assert(std::size(levels) == ErrorGui + 1, "levels must match LogLevelGui");

void LogWindow::message(LogLevelGui level, const char *fmt, va_list args)
{
   va_list args_copy;
   va_copy(args_copy, args);
   const int len = vsnprintf(nullptr, 0, fmt, args_copy);
   va_end(args_copy);

   if (len < 0) { return; }

   std::string text(static_cast<size_t>(len), '\0');
   vsnprintf(text.data(), text.size() + 1, fmt, args);

   line_open_ = false;
   stream(level, text);
   line_open_ = false;
}

void LogWindow::stream(LogLevelGui level, std::string_view text)
{
   while (!text.empty()) {
      const size_t eol = text.find('\n');
      const std::string_view chunk = text.substr(0, eol);
      text.remove_prefix(eol == std::string_view::npos ? text.size() : eol + 1);

      if (!line_open_ || lines_.back().level != level) {
         lines_.push_back({level, {}});
         bytes_ += sizeof(Line);
      }

      Line &line = lines_.back();
      line.text.append(chunk);
      bytes_ += chunk.size();
      line_open_ = eol == std::string_view::npos;

      // Continuing a line may change whether it matches the text filter
      const uint64_t id = first_id_ + lines_.size() - 1;
      if (!visible_.empty() && visible_.back() == id) { visible_.pop_back(); }
      if (is_visible(line)) { visible_.push_back(id); }
   }

   while (bytes_ > max_bytes_ && lines_.size() > 1) {
      bytes_ -= sizeof(Line) + lines_.front().text.size();
      lines_.pop_front();
      if (!visible_.empty() && visible_.front() == first_id_) { visible_.pop_front(); }
      first_id_++;
   }
}

void LogWindow::clear()
{
   lines_.clear();
   visible_.clear();
   first_id_ = 0;
   bytes_ = 0;
   line_open_ = false;
}

bool LogWindow::is_visible(const Line &line) const
{
   const bool level_ok = cumulative_ ? line.level >= level_ : line.level == level_;
   const char *text = line.text.c_str();

   return level_ok && filter_.PassFilter(text, text + line.text.size());
}

void LogWindow::refilter()
{
   visible_.clear();

   uint64_t id = first_id_;
   for (const Line &line : lines_) {
      if (is_visible(line)) { visible_.push_back(id); }
      id++;
   }

   follow_tail_ = true;
   last_scroll_ = 0.0F;
}

std::string LogWindow::to_string() const
{
   std::string buf;

   for (const Line &line : lines_) {
      buf += levels[line.level].prefix;
      buf += line.text;
      buf += '\n';
   }

   return buf;
}

void LogWindow::draw_filters()
{
   bool changed = false;

   for (int i = DebugGui; i <= ErrorGui; ++i) {
      ImGui::PushStyleColor(ImGuiCol_Text, levels[i].color);
      if (ImGui::RadioButton(levels[i].label, level_ == i)) {
         level_ = static_cast<LogLevelGui>(i);
         changed = true;
      }
      ImGui::PopStyleColor();
      ImGui::SameLine();
   }

   changed |= ImGui::Checkbox(ICON_FA_SORT_AMOUNT_DESC " Cumulative", &cumulative_);
   changed |= filter_.Draw(ICON_FA_SEARCH " Filter (inc,-exc)");

   if (changed) { refilter(); }
}

void LogWindow::draw()
{
   if (ImGui::Button(ICON_FA_FILES_O " Copy")) { ImGui::SetClipboardText(to_string().c_str()); }
   ImGui::SameLine();
   if (ImGui::Button(ICON_FA_FILE_O " Clear")) { clear(); }

   if (ImGui::CollapsingHeader(ICON_FA_FILTER " Filters")) { draw_filters(); }

   // The clipper only submits the lines on screen, hence the content width varies while scrolling.
   // Always showing the horizontal scrollbar prevents the height from changing as a result.
   if (ImGui::BeginChild("lines", ImVec2(0.0F, 0.0F), ImGuiChildFlags_None,
                         ImGuiWindowFlags_HorizontalScrollbar | ImGuiWindowFlags_AlwaysHorizontalScrollbar)) {

      ImGui::PushStyleVar(ImGuiStyleVar_ItemSpacing, ImVec2(4.0F, 1.0F));

      ImGuiListClipper clipper;
      clipper.Begin(static_cast<int>(visible_.size()));
      while (clipper.Step()) {
         for (int i = clipper.DisplayStart; i < clipper.DisplayEnd; ++i) {
            const Line &line = lines_[visible_[i] - first_id_];
            const char *text = line.text.c_str();

            ImGui::PushStyleColor(ImGuiCol_Text, levels[line.level].color);
            ImGui::TextUnformatted(text, text + line.text.size());
            ImGui::PopStyleColor();
         }
      }

      ImGui::PopStyleVar();

      // Follow new lines until the user scrolls up, and again once back at the bottom.
      // Just testing for the bottom is not enough: shrinking the window also moves away from it.
      const float scroll = ImGui::GetScrollY();
      follow_tail_ = scroll >= ImGui::GetScrollMaxY() || (follow_tail_ && scroll >= last_scroll_);
      if (follow_tail_) { ImGui::SetScrollHereY(1.0F); }
      last_scroll_ = scroll;
   }
   ImGui::EndChild();
}
