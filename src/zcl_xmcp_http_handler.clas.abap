"! <p class="shorttext synchronized" lang="en">XMCP: Handler of the HTTP service</p>
"! Adapter for an HTTP service (ABAP Cloud): copies the request into the
"! plain structure of the core and the answer back. The server is named by
"! the path behind the service, <em>.../sales/orders</em>, or, where a
"! service takes no path, by the query fields <em>area</em> and <em>server</em>.
CLASS zcl_xmcp_http_handler DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_service_extension.

  PRIVATE SECTION.
    METHODS path_of
      IMPORTING request       TYPE REF TO if_web_http_request
      RETURNING VALUE(result) TYPE string
      RAISING   cx_web_message_error.

ENDCLASS.


CLASS zcl_xmcp_http_handler IMPLEMENTATION.

  METHOD if_http_service_extension~handle_request.
    DATA plain TYPE zif_xmcp_protocol=>ty_request.

    TRY.
        plain-method = request->get_method( ).
        plain-path = path_of( request ).
        plain-body = request->get_text( ).
        LOOP AT request->get_header_fields( ) ASSIGNING FIELD-SYMBOL(<field>).
          APPEND VALUE #( name  = <field>-name
                          value = <field>-value ) TO plain-headers.
        ENDLOOP.

        DATA(answer) = zcl_xmcp_endpoint=>handle_registered( plain ).

        response->set_status( answer-status ).
        LOOP AT answer-headers ASSIGNING FIELD-SYMBOL(<header>).
          response->set_header_field( i_name  = <header>-name
                                      i_value = <header>-value ).
        ENDLOOP.
        IF answer-body IS NOT INITIAL.
          response->set_text( answer-body ).
        ENDIF.
      CATCH cx_web_message_error.
        " The request cannot be read or the answer cannot be written; the
        " framework answers with its own error
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD path_of.
    CONSTANTS c_path_info TYPE string VALUE `~path_info`.

    result = request->get_header_field( c_path_info ).
    SPLIT result AT `/` INTO TABLE DATA(parts).
    DELETE parts WHERE table_line IS INITIAL.
    IF lines( parts ) < 2.
      result = |/{ request->get_form_field( `area` ) }/{ request->get_form_field( `server` ) }|.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
