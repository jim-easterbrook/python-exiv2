// python-exiv2 - Python interface to libexiv2
// http://github.com/jim-easterbrook/python-exiv2
// Copyright (C) 2021-26  Jim Easterbrook  jim@jim-easterbrook.me.uk
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.

%module(package="exiv2") types

#ifndef SWIGIMPORTED
%constant char* __doc__ = "Exiv2 metadata data types and utility classes.";
#endif

%include "shared/preamble.i"
%include "shared/buffers.i"
%include "shared/private_data.i"
%include "shared/slots.i"

%include "stdint.i"
%include "std_pair.i"
%include "std_string.i"

// Add enum table to Sphinx docs
%pythoncode %{
import sys
if 'sphinx' in sys.modules:
    __doc__ += '''

.. rubric:: Enums

.. autosummary::

    AccessMode
    ByteOrder
    MetadataId
    TypeId
'''
%}

// Catch all C++ exceptions
EXCEPTION()

// Some calls don't raise exceptions
%noexception Exiv2::DataBuf::data;
%noexception Exiv2::DataBuf::reset;
%noexception Exiv2::DataBuf::size;

// Function to set location of localisation files
// (types.hpp includes exiv2's localisation stuff)
%{
#ifdef EXV_ENABLE_NLS
#if defined _WIN32 && !defined __CYGWIN__
// Avoid needing to find libintl.h probably installed with Conan
extern "C" {
extern char* libintl_bindtextdomain(const char* domainname,
                                    const char* dirname);
static inline char* bindtextdomain(const char* __domainname,
                                    const char* __dirname) {
  return libintl_bindtextdomain(__domainname, __dirname);
}
}
#else
#include "libintl.h"
#endif
#endif // EXV_ENABLE_NLS
%}
%inline %{
void _set_locale_dir(const char* dirname) {
#ifdef EXV_ENABLE_NLS
    // initialise libexiv2's translator by asking it for a string
    Exiv2::exvGettext("dummy");
    // reset libexiv2's translator to use our directory
    bindtextdomain("exiv2", dirname);
#endif
};
%}
%pythoncode %{
import os
_dir = os.path.join(os.path.dirname(__file__), 'locale')
if os.path.isdir(_dir):
    _set_locale_dir(_dir)
%}

// Make various enums more Pythonic
#ifndef SWIGIMPORTED
DEFINE_ENUM(AccessMode, 2)
DEFINE_ENUM(ByteOrder,)
DEFINE_ENUM(MetadataId, 2)
DEFINE_ENUM(TypeId,)
#else
IMPORT_ENUM(_types, AccessMode)
IMPORT_ENUM(_types, ByteOrder)
IMPORT_ENUM(_types, MetadataId)
IMPORT_ENUM(_types, TypeId)
#endif

// Make Exiv2::DataBuf behave more like a tuple of ints
%extend Exiv2::DataBuf {
    bool __eq__(const Exiv2::byte *pData, size_t size) {
        if ($self->size() != size)
            return false;
        return $self->cmpBytes(0, pData, size) == 0;
    }
    bool __ne__(const Exiv2::byte *pData, size_t size) {
        if ($self->size() != size)
            return true;
        return $self->cmpBytes(0, pData, size) != 0;
    }
}
SQ_LENGTH(Exiv2::DataBuf, self->size())

// Memory efficient conversion of Exiv2::DataBuf return values
%typemap(out) Exiv2::DataBuf %{
    $result = SWIG_NewPointerObj(
        new $type($1), $&1_descriptor, SWIG_POINTER_OWN);
%}

// Allow Exiv2::DataBuf to be initialised from a Python buffer
INPUT_BUFFER_RO(const Exiv2::byte *pData, size_t size)

// Expose Exiv2::DataBuf contents as a Python buffer
%fragment("buffer_fill_info"{Exiv2::DataBuf}, "header") {
static int buffer_fill_info(Exiv2::DataBuf* self, Py_buffer* view,
                            PyObject* exporter, int flags) {
    return PyBuffer_FillInfo(view, exporter, self->data(),
                             self->size(), 0, flags);
};
}
EXPOSE_OBJECT_BUFFER(Exiv2::DataBuf)

// Convert pData_ and data() result to a memoryview
RETURN_VIEW(Exiv2::byte* pData_, arg1->size(), PyBUF_WRITE,
            Exiv2::DataBuf::pData_)
RETURN_VIEW(Exiv2::byte* data, arg1->size(), PyBUF_WRITE,
            Exiv2::DataBuf::data)
DEFINE_VIEW_CALLBACK(Exiv2::DataBuf,)

// Release memoryview when other functions are called
%typemap(ret, fragment="memoryview_funcs")
        (void alloc), (void reset), (void resize) %{
    if (release_views(self) < 0) {
        Py_DECREF($result);
        SWIG_fail;
    }
%}

// Allow a Python buffer to be passed to Exiv2::cmpBytes
INPUT_BUFFER_RO(const void *buf, size_t bufsize)

// Some things are read-only
%immutable Exiv2::DataBuf::size_;
%immutable Exiv2::DataBuf::pData_;

// Hide parts of Exiv2::DataBuf that Python shouldn't see
%ignore Exiv2::DataBuf::c_data;
%ignore Exiv2::DataBuf::c_str;
%ignore Exiv2::DataBuf::data(size_t offset);
%ignore Exiv2::DataBuf::release;
%ignore Exiv2::DataBuf::reset(std::pair<byte*, long>);
%ignore Exiv2::DataBuf::read_uint8;
%ignore Exiv2::DataBuf::read_uint16;
%ignore Exiv2::DataBuf::read_uint32;
%ignore Exiv2::DataBuf::read_uint64;
%ignore Exiv2::DataBuf::write_uint8;
%ignore Exiv2::DataBuf::write_uint16;
%ignore Exiv2::DataBuf::write_uint32;
%ignore Exiv2::DataBuf::write_uint64;
%ignore Exiv2::DataBuf::operator=;
// Exiv2 v1.0.0 makes DataBuf iterable. We don't need that as we already have
// a Python buffer interface.
%ignore Exiv2::DataBuf::iterator;
%ignore Exiv2::DataBuf::const_iterator;
%ignore Exiv2::DataBuf::begin;
%ignore Exiv2::DataBuf::cbegin;
%ignore Exiv2::DataBuf::end;
%ignore Exiv2::DataBuf::cend;

// Ignore slice stuff that SWIG can't understand
%ignore makeSlice;

// Ignore DataBufRef auxiliary type
%ignore Exiv2::DataBufRef;
%ignore Exiv2::DataBuf::DataBuf(const DataBufRef&);
%ignore Exiv2::DataBuf::DataBuf(const DataBuf&);
%ignore Exiv2::DataBuf::operator DataBufRef;

// Ignore stuff that Python doesn't need
%ignore Exiv2::Blob;
%ignore Exiv2::exifTime;
%ignore Exiv2::isHex;
%ignore Exiv2::WriteMethod;
%ignore Exiv2::getDouble;
%ignore Exiv2::getFloat;
%ignore Exiv2::getLong;
%ignore Exiv2::getRational;
%ignore Exiv2::getShort;
%ignore Exiv2::getULong;
%ignore Exiv2::getULongLong;
%ignore Exiv2::getURational;
%ignore Exiv2::getUShort;
%ignore Exiv2::getValue;
%ignore Exiv2::d2Data;
%ignore Exiv2::f2Data;
%ignore Exiv2::l2Data;
%ignore Exiv2::r2Data;
%ignore Exiv2::s2Data;
%ignore Exiv2::ul2Data;
%ignore Exiv2::ull2Data;
%ignore Exiv2::ur2Data;
%ignore Exiv2::us2Data;
%ignore Exiv2::toData;
%ignore Exiv2::floatToRationalCast;
%ignore Exiv2::hexdump;
%ignore Exiv2::parseLong;
%ignore Exiv2::parseFloat;
%ignore Exiv2::parseRational;
%ignore Exiv2::parseInt64;
%ignore Exiv2::parseUint32;
%ignore Exiv2::s2ws;
%ignore Exiv2::ws2s;
%ignore Exiv2::operator<<;
%ignore Exiv2::operator>>;

%include "exiv2/types.hpp"

%template(URational) std::pair<uint32_t, uint32_t>;
%template(Rational) std::pair<int32_t, int32_t>;
%typemap(doctype) std::pair<uint32_t, uint32_t> "(int, int) tuple";
%typemap(doctype) std::pair<int32_t, int32_t> "(int, int) tuple";
