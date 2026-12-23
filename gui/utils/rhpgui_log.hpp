#ifndef RHPGUI_LOG_HPP
#define RHPGUI_LOG_HPP

#include <cstdarg>
#include <cstddef>
#include <cstdint>
#include <deque>
#include <string>
#include <string_view>

#include "imgui.h"
#include "rhp_gui_data.h"

/** Content of the log window.
 *
 * This is ExampleAppLog from imgui_demo.cpp, plus log levels and a memory bound.
 * It only relies on stock Dear ImGui helpers (ImGuiTextFilter, ImGuiListClipper).
 */
class LogWindow {
public:
   /** @param max_bytes  memory budget; the oldest lines are dropped to stay below it */
   explicit LogWindow(size_t max_bytes) : max_bytes_(max_bytes) {}

   /** Add a complete message: the next one always starts on a new line */
   void message(LogLevelGui level, const char *fmt, va_list args);

   /** Add verbatim text, that may end in the middle of a line.
    *  The next chunk with the same level then continues that line. */
   void stream(LogLevelGui level, std::string_view text);

   void clear();

   /** Draw into the current ImGui window */
   void draw();

private:
   struct Line {
      LogLevelGui level;
      std::string text;
   };

   bool is_visible(const Line &line) const;
   void refilter();
   void draw_filters();
   std::string to_string() const;

   const size_t max_bytes_;
   size_t bytes_ = 0;

   std::deque<Line> lines_;
   uint64_t first_id_ = 0;         // ID of lines_.front(); IDs are consecutive
   std::deque<uint64_t> visible_;  // IDs of the lines passing the filters, for random access by the clipper
   bool line_open_ = false;        // The last line has not been terminated yet

   LogLevelGui level_ = InfoGui;
   bool cumulative_ = true;        // Show level_ and above, rather than level_ only
   ImGuiTextFilter filter_;

   bool follow_tail_ = true;
   float last_scroll_ = 0.0F;
};

#endif // RHPGUI_LOG_HPP
