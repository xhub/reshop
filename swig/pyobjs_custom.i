%{

#define HACK_SWIG_DESCRIPTOR(x) MY_CONCAT(SWIGTYPE_p, x)

SWIGINTERN PyObject * rhpPy_EmpDagNode(const rhp_mdl_t *mdl, unsigned idx)

{
   unsigned nmps = rhp_empdag_getnmps(mdl);

   if (idx < nmps) {

      rhp_mathprgm_t *mp = rhp_empdag_getmp(mdl, idx);
      if (!mp) {
         PyErr_Format(PyExc_RuntimeError, "EMPDAG MP #%u is NULL", idx);
         return NULL;
      }

      return SWIG_NewPointerObj_(SWIG_as_voidptr(mp), HACK_SWIG_DESCRIPTOR(rhp_mathprgm), SWIG_POINTER_OWN | 0);
   }

   unsigned nnodes = rhp_empdag_getnnodes(mdl);

   if (idx >= nnodes) {
      PyErr_Format(PyExc_RuntimeError, "requested EmpDag nodes #%u but only %u exist", idx, nnodes);
      return NULL;
   }

      rhp_nash_equilibrium_t *nash = rhp_empdag_getnash(mdl, idx);
      if (!nash) {
         PyErr_Format(PyExc_RuntimeError, "Nash #%u is NULL", idx);
         return NULL;
      }

      return SWIG_NewPointerObj_(SWIG_as_voidptr(nash), HACK_SWIG_DESCRIPTOR(rhp_nash_equilibrium), SWIG_POINTER_OWN | 0);
}

%}


%runtime %{

SWIGINTERN PyObject * rhpPy_EmpDagNode(const rhp_mdl_t *mdl, unsigned idx);
/* custome tp_iter for the iterator */
SWIGINTERN PyObject* rhpCustomIterator_iter(PyObject *self) {
        Py_INCREF(self);
        return self;
    }

SWIGINTERN PyObject* AequvarIter_str(PyObject *self);

// Custom C struct for the iterator object
typedef struct {
    PyObject_HEAD
    PyObject *container;
    struct rhp_avar *avar; // A reference to the container object we're iterating over
    unsigned idx;  // The current position in the iteration
    unsigned sz;  // The current position in the iteration
} AvarIterObject;

// Deallocator for the iterator object
static void AvarIter_dealloc(AvarIterObject *self) {
    Py_XDECREF(self->container);
    Py_TYPE(self)->tp_free((PyObject *)self);
}

// __next__ method for the iterator. Returns the next item.
static PyObject *AvarIter_next(PyObject *self) {
    AvarIterObject *it = (AvarIterObject *)self;
    struct rhp_avar *avar = it->avar;

    if (!avar) {
       PyErr_SetString(PyExc_RuntimeError, "No abstract variable in iterator!");
       return NULL;
    }

    // Check if we've reached the end of the data
    if (it->idx >= it->sz) {
        PyErr_SetNone(PyExc_StopIteration); // Set the StopIteration exception
        it->idx = 0; // Reset for next iteration of the container
        return NULL; // Return NULL to signal the end
    }

    // Get the value and create a new Python object
    rhp_idx value;
    int rc = rhp_avar_get(it->avar, it->idx++, &value);
    if (rc != RHP_OK) {
       PyErr_SetString(PyExc_RuntimeError, rhp_status_descr(rc));
       return NULL;
    }

     return PyInt_FromLong(value);
}

// AvarIter Type Definition
static PyTypeObject AvarIter_Type = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "AvarIter",
    .tp_doc = "Iterator for Avar objects",
    .tp_basicsize = sizeof(AvarIterObject),
    .tp_flags = Py_TPFLAGS_DEFAULT,
    .tp_new = PyType_GenericNew,
    .tp_dealloc = (destructor)AvarIter_dealloc,
    .tp_str = (reprfunc)AequvarIter_str,
    .tp_iter = (getiterfunc)rhpCustomIterator_iter,       // Defines the iterator interface
    .tp_iternext = (iternextfunc)AvarIter_next, // Defines the next item logic
};

typedef struct {
    PyObject_HEAD
    PyObject *container;
    struct rhp_aequ *aequ; // A reference to the container object we're iterating over
    unsigned idx;  // The current position in the iteration
    unsigned sz;  // The current position in the iteration
} AequIterObject;

// Deallocator for the iterator object
static void AequIter_dealloc(AequIterObject *self) {
    Py_XDECREF(self->container);
    Py_TYPE(self)->tp_free((PyObject *)self);
}

// __next__ method for the iterator. Returns the next item.
static PyObject *AequIter_next(PyObject *self) {
    AequIterObject *it = (AequIterObject *)self;
    struct rhp_aequ *aequ = it->aequ;

    if (!aequ) {
       PyErr_SetString(PyExc_RuntimeError, "No abstract equiable in iterator!");
       return NULL;
    }

    // Check if we've reached the end of the data
    if (it->idx >= it->sz) {
        PyErr_SetNone(PyExc_StopIteration); // Set the StopIteration exception
        it->idx = 0; // Reset for next iteration of the container
        return NULL; // Return NULL to signal the end
    }

    // Get the value and create a new Python object
    rhp_idx value;
    int rc = rhp_aequ_get(it->aequ, it->idx++, &value);
    if (rc != RHP_OK) {
       PyErr_SetString(PyExc_RuntimeError, rhp_status_descr(rc));
       return NULL;
    }

     return PyInt_FromLong(value);
}

// AequIter Type Definition
static PyTypeObject AequIter_Type = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "AequIter",
    .tp_doc = "Iterator for Aequ objects",
    .tp_basicsize = sizeof(AequIterObject),
    .tp_flags = Py_TPFLAGS_DEFAULT,
    .tp_new = PyType_GenericNew,
    .tp_dealloc = (destructor)AequIter_dealloc,
    .tp_str = (reprfunc)AequvarIter_str,
    .tp_iter = (getiterfunc)rhpCustomIterator_iter,       // Defines the iterator interface
    .tp_iternext = (iternextfunc)AequIter_next, // Defines the next item logic
};

SWIGINTERN PyObject* AequvarIter_str(PyObject *o) {

      char *type;
      const char *typename;
      size_t sz;
      if (PyObject_TypeCheck(o, &AvarIter_Type)) {
         AvarIterObject *it = (AvarIterObject*)o;
         type = "variable";
         typename = rhp_avar_gettypename(it->avar);
         sz = rhp_avar_size(it->avar);
      } else if (PyObject_TypeCheck(o, &AequIter_Type)) {
         AequIterObject *it = (AequIterObject*)o;
         type = "equation";
         typename = rhp_aequ_gettypename(it->aequ);
         sz = rhp_aequ_size(it->aequ);
      } else {
         return PyUnicode_FromString("ERROR: Invalid iterator type");
      }

      return PyUnicode_FromFormat("Iterator for abstract %s of type '%s' and size %zu",
                                  type, typename, sz);
}
%}

%wrapper %{

   PyObject* rhp_avar_iter(PyObject *o) {
      SwigPyObject *swigobj = (SwigPyObject *)o;

      // Sanity checks
      if (!swigobj->ptr) {
          PyErr_SetString(PyExc_BufferError, "SWIG pointer is NULL.");
          return NULL;
      }

      AvarIterObject *it = (AvarIterObject *)PyObject_CallObject((PyObject *)&AvarIter_Type, NULL);
      if (!it) { return NULL; }

      it->container = o;
      it->avar = swigobj->ptr;
      it->sz = rhp_avar_size(it->avar); 
      it->idx = 0; 

      Py_INCREF(o);

      return (PyObject*)it;
   }

PyObject* rhp_aequ_iter(PyObject *o)
{
      SwigPyObject *swigobj = (SwigPyObject *)o;

      // Sanity checks
      if (!swigobj->ptr) {
          PyErr_SetString(PyExc_BufferError, "SWIG pointer is NULL.");
          return NULL;
      }

      AequIterObject *it = (AequIterObject *)PyObject_CallObject((PyObject *)&AequIter_Type, NULL);
      if (!it) { return NULL; }

      it->container = o;
      it->aequ = swigobj->ptr;
      it->sz = rhp_aequ_size(it->aequ); 
      it->idx = 0; 

      Py_INCREF(o);

      return (PyObject*)it;
   }



SWIGINTERN PyObject* rhpEmpDagIteratorPy_iternext(PyObject *self)
{
    rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)self;

    if (!it->mdl) {
       PyErr_SetString(PyExc_RuntimeError, "No Model in iterator!");
       return NULL;
    }

    while (it->current < it->max) {

        unsigned idx = it->current++;
        const char *name = rhp_empdag_getnodename(it->mdl, idx);

        if (!name) {
           PyErr_SetString(PyExc_RuntimeError, "Could not get EmpDag node name");
           return NULL;
        }

        it->current++;

        return SWIG_FromCharPtr(name);
    }

    return NULL;
}

SWIGINTERN PyObject* rhpEmpDagItemsPy_iternext(PyObject *self)
{
    rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)self;

    if (!it->mdl) {
       PyErr_SetString(PyExc_RuntimeError, "No Model in iterator!");
       return NULL;
    }

    while (it->current < it->max) {

        unsigned idx = it->current++;
        const char *name = rhp_empdag_getnodename(it->mdl, idx);

        if (!name) {
           PyErr_SetString(PyExc_RuntimeError, "Could not get node name");
           return NULL;
        }

        PyObject *value = rhpPy_EmpDagNode(it->mdl, idx);

        if (!value) {
           PyErr_SetString(PyExc_RuntimeError, "Could not get node object");
           return NULL;
        }

        PyObject *key = SWIG_FromCharPtr(name);

        return PyTuple_Pack(2, key, value);
    }

    return NULL;
}

SWIGINTERN PyObject* rhpEmpDagValuesPy_iternext(PyObject *self)
{
    rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)self;

    if (!it->mdl) {
       PyErr_SetString(PyExc_RuntimeError, "No Model in iterator!");
       return NULL;
    }

    while (it->current < it->max) {

        PyObject *value = rhpPy_EmpDagNode(it->mdl, it->current++);

    }

    return NULL;
}

%}

%runtime %{

SWIGINTERN PyObject* rhpEmpDagIteratorPy_iternext(PyObject *self);
SWIGINTERN PyObject* rhpEmpDagItemsPy_iternext(PyObject *self);
SWIGINTERN PyObject* rhpEmpDagValuesPy_iternext(PyObject *self);

typedef struct {
    PyObject_HEAD
    PyObject *mdlPy;
    const rhp_mdl_t *mdl;
    uint64_t current;
    uint64_t max;
} rhpEmpDagIteratorPy;


SWIGINTERN PyObject* cmexCustomIterator_iter(PyObject *self)
{
    Py_INCREF(self);
    return self;
}

SWIGINTERN void rhpEmpDagIteratorPy_dealloc(rhpEmpDagIteratorPy *self)
{
    Py_XDECREF(self->mdlPy);
    Py_TYPE(self)->tp_free((PyObject *)self);
}

SWIGINTERN PyObject* rhpEmpDagIteratorPy_str(PyObject *o)
{
   rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)o;

   return PyUnicode_FromFormat("Iterator for container #%u", rhp_mdl_getid(it->mdl));
}

SWIGINTERN  PyObject* rhpEmpDagIteratorPy_repr_pretty(PyObject *self,  PyObject *args)
{
    PyObject *p;
    int cycle;

    if (!PyArg_ParseTuple(args, "Op", &p, &cycle)) {
        return NULL;
    }

   PyObject *str = rhpEmpDagIteratorPy_str(self);
   return PyObject_CallMethodObjArgs(p, SWIG_Python_str_FromChar("text"), str, NULL);
}

static PyMethodDef rhpEmpDagIteratorPy_methods[] = {
    // { "method_name", C_function_pointer, calling_convention, "docstring" }
    {"_repr_pretty_", (PyCFunction)rhpEmpDagIteratorPy_repr_pretty, METH_VARARGS, "IPython pretty print integration"},
    {NULL, NULL, 0, NULL}  // Sentinel indicating the end of the array
};

SWIGINTERN PyTypeObject rhpEmpDagKeysPyType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "rhp.EmpDagIterator",
    .tp_doc = "A custom iterable object for an EmpDag",
    .tp_basicsize = sizeof(rhpEmpDagIteratorPy),
    //.tp_itemsize = 0,
    .tp_flags = Py_TPFLAGS_DEFAULT,
    .tp_new = PyType_GenericNew,
    .tp_dealloc = (destructor)rhpEmpDagIteratorPy_dealloc,
    .tp_str = (reprfunc)rhpEmpDagIteratorPy_str,
    .tp_iter = (getiterfunc)rhpCustomIterator_iter,
    .tp_iternext = rhpEmpDagIteratorPy_iternext,

    .tp_methods = rhpEmpDagIteratorPy_methods,
};

SWIGINTERN PyObject* rhpEmpDagItemsPy_str(PyObject *o) {

   rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)o;

   const rhp_mdl_t *mdl = it->mdl;
   unsigned mdlid = rhp_mdl_getid(mdl);
   const char *mdlname = rhp_mdl_getname(mdl);
   const char *mdlbackendname = rhp_mdl_getbackendname(mdl);

   return PyUnicode_FromFormat("Item Iterator for EmpDag of %s model '%s' (#%u)",
                                mdlbackendname, mdlname, mdlid);
}

SWIGINTERN  PyObject* rhpEmpDagItemsPy_repr_pretty(PyObject *self,  PyObject *args) {
    PyObject *p;
    int cycle;

    if (!PyArg_ParseTuple(args, "Op", &p, &cycle)) {
        return NULL;
    }

   PyObject *str = rhpEmpDagItemsPy_str(self);
   return PyObject_CallMethodObjArgs(p, SWIG_Python_str_FromChar("text"), str, NULL);
}

static PyMethodDef rhpEmpDagItemsPy_methods[] = {
    // { "method_name", C_function_pointer, calling_convention, "docstring" }
    {"_repr_pretty_", (PyCFunction)rhpEmpDagItemsPy_repr_pretty, METH_VARARGS, "IPython pretty print integration"},
    {NULL, NULL, 0, NULL}  // Sentinel indicating the end of the array
};

SWIGINTERN PyTypeObject rhpEmpDagItemsPyType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "reshop.EmpDagItems",
    .tp_doc = "A custom items() object for an EmpDag",
    .tp_basicsize = sizeof(rhpEmpDagIteratorPy),
    //.tp_itemsize = 0,
    .tp_flags = Py_TPFLAGS_DEFAULT,
    .tp_new = PyType_GenericNew,
    .tp_dealloc = (destructor)rhpEmpDagIteratorPy_dealloc,
    .tp_str = (reprfunc)rhpEmpDagItemsPy_str,
    .tp_iter = (getiterfunc)rhpCustomIterator_iter,
    .tp_iternext = rhpEmpDagItemsPy_iternext,

    .tp_methods = rhpEmpDagItemsPy_methods,
};

SWIGINTERN PyObject* rhpEmpDagValuesPy_str(PyObject *o) {

   rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)o;

   const rhp_mdl_t *mdl = it->mdl;
   unsigned mdlid = rhp_mdl_getid(mdl);
   const char *mdlname = rhp_mdl_getname(mdl);
   const char *mdlbackendname = rhp_mdl_getbackendname(mdl);

   return PyUnicode_FromFormat("Value Iterator for EmpDag of %s model '%s' (#%u)",
                                mdlbackendname, mdlname, mdlid);
}

SWIGINTERN  PyObject* rhpEmpDagValuesPy_repr_pretty(PyObject *self,  PyObject *args) {
    PyObject *p;
    int cycle;

    if (!PyArg_ParseTuple(args, "Op", &p, &cycle)) {
        return NULL;
    }

   PyObject *str = rhpEmpDagValuesPy_str(self);
   return PyObject_CallMethodObjArgs(p, SWIG_Python_str_FromChar("text"), str, NULL);
}

static PyMethodDef rhpEmpDagValuesPy_methods[] = {
    // { "method_name", C_function_pointer, calling_convention, "docstring" }
    {"_repr_pretty_", (PyCFunction)rhpEmpDagValuesPy_repr_pretty, METH_VARARGS, "IPython pretty print integration"},
    {NULL, NULL, 0, NULL}  // Sentinel indicating the end of the array
};

SWIGINTERN PyTypeObject rhpEmpDagValuesPyType = {
    PyVarObject_HEAD_INIT(NULL, 0)
    .tp_name = "reshop.EmpDagValues",
    .tp_doc = "A custom items() object for an EmpDag",
    .tp_basicsize = sizeof(rhpEmpDagIteratorPy),
    //.tp_itemsize = 0,
    .tp_flags = Py_TPFLAGS_DEFAULT,
    .tp_new = PyType_GenericNew,
    .tp_dealloc = (destructor)rhpEmpDagIteratorPy_dealloc,
    .tp_str = (reprfunc)rhpEmpDagValuesPy_str,
    .tp_iter = (getiterfunc)rhpCustomIterator_iter,
    .tp_iternext = rhpEmpDagValuesPy_iternext,

    .tp_methods = rhpEmpDagValuesPy_methods,
};

PyObject* rhpEmpDagPy_iter(PyObject *o) {
   SwigPyObject *swigobj = (SwigPyObject *)o;

   EmpDag *co = (EmpDag *)swigobj->ptr;
   // Sanity checks
   if (!co) {
       PyErr_SetString(PyExc_BufferError, "SWIG pointer is NULL.");
       return NULL;
   }

   rhpEmpDagIteratorPy *it = (rhpEmpDagIteratorPy *)PyObject_CallObject((PyObject *)&rhpEmpDagKeysPyType, NULL);
   if (!it) { return NULL; }

   it->mdlPy = o;
   it->mdl = co->mdl;
   it->max = rhp_empdag_getnnodes(co->mdl); 
   it->current = 1; 

   Py_INCREF(o);

   return (PyObject*)it;
}

%}

%init %{
    // Finalize and register the iterator types
    if (PyType_Ready(&AvarIter_Type) < 0) return -1;
    if (PyType_Ready(&AequIter_Type) < 0) return -1;

    if (PyType_Ready(&rhpEmpDagKeysPyType) < 0) return -1;
    if (PyType_Ready(&rhpEmpDagItemsPyType) < 0) return -1;
    if (PyType_Ready(&rhpEmpDagValuesPyType) < 0) return -1;
%}
