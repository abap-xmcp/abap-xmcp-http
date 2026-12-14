*"* use this source file for your ABAP unit test classes

"! Request and response are test doubles; the registry table is replaced by a double
CLASS ltc_handler DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CONSTANTS c_echo_answer TYPE string
      VALUE `{"jsonrpc":"2.0","id":1,"result":{"resultType":"complete","content":[{"type":"text","text":"hello"}],"isError":false}}`.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    DATA request TYPE REF TO if_web_http_request.
    DATA response TYPE REF TO if_web_http_response.
    DATA headers TYPE if_web_http_request=>name_value_pairs.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    "! A correct call of the tool echo of the self-test server
    METHODS given_request
      IMPORTING method TYPE string DEFAULT `POST`
                path   TYPE string DEFAULT `/xmcp/selftest`
                area   TYPE string OPTIONAL
                server TYPE string OPTIONAL
      RAISING   cx_static_check.

    METHODS expect_status
      IMPORTING status TYPE i
      RAISING   cx_static_check.

    METHODS expect_body
      IMPORTING body TYPE string
      RAISING   cx_static_check.

    METHODS expect_no_body
      RAISING cx_static_check.

    METHODS run_and_verify
      RAISING cx_static_check.

    METHODS answers_registered_server FOR TESTING RAISING cx_static_check.
    METHODS takes_server_from_query FOR TESTING RAISING cx_static_check.
    METHODS answers_unknown_server FOR TESTING RAISING cx_static_check.
    METHODS refuses_get FOR TESTING RAISING cx_static_check.
    METHODS refuses_foreign_origin FOR TESTING RAISING cx_static_check.
    METHODS accepts_own_origin FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_handler IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( VALUE #( ( 'ZXMCP_SERVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    environment->clear_doubles( ).
    NEW zcl_xmcp_selftest_install( )->run( ).
    request ?= cl_abap_testdouble=>create( 'IF_WEB_HTTP_REQUEST' ).
    response ?= cl_abap_testdouble=>create( 'IF_WEB_HTTP_RESPONSE' ).
    headers = VALUE #( ( name = `mcp-protocol-version` value = `2026-07-28` )
                       ( name = `mcp-method` value = `tools/call` )
                       ( name = `mcp-name` value = `echo` ) ).
  ENDMETHOD.

  METHOD given_request.
    cl_abap_testdouble=>configure_call( request )->returning( method ).
    request->get_method( ).
    cl_abap_testdouble=>configure_call( request )->returning( path ).
    request->get_header_field( `~path_info` ).
    cl_abap_testdouble=>configure_call( request )->returning( area ).
    request->get_form_field( `area` ).
    cl_abap_testdouble=>configure_call( request )->returning( server ).
    request->get_form_field( `server` ).
    cl_abap_testdouble=>configure_call( request )->returning(
        `{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"echo","arguments":{"text":"hello"},` &&
        `"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}` ).
    request->get_text( ).
    cl_abap_testdouble=>configure_call( request )->returning( headers ).
    request->get_header_fields( ).
  ENDMETHOD.

  METHOD expect_status.
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_status( status ).
  ENDMETHOD.

  METHOD expect_body.
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_text( body ).
  ENDMETHOD.

  METHOD expect_no_body.
    cl_abap_testdouble=>configure_call( response )->ignore_all_parameters( )->and_expect( )->is_never_called( ).
    response->set_text( `` ).
  ENDMETHOD.

  METHOD run_and_verify.
    NEW zcl_xmcp_http_handler( )->if_http_service_extension~handle_request( request  = request
                                                                             response = response ).
    cl_abap_testdouble=>verify_expectations( response ).
  ENDMETHOD.

  METHOD answers_registered_server.
    given_request( ).
    expect_status( 200 ).
    expect_body( c_echo_answer ).
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_header_field( i_name  = `Content-Type`
                                i_value = `application/json` ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD takes_server_from_query.
    given_request( path   = ``
                   area   = `xmcp`
                   server = `selftest` ).
    expect_status( 200 ).
    expect_body( c_echo_answer ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD answers_unknown_server.
    given_request( path = `/xmcp/nobody` ).
    expect_status( 404 ).
    expect_body( `{"jsonrpc":"2.0","id":null,"error":{"code":-32600,"message":"Unknown server: xmcp/nobody"}}` ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD refuses_get.
    given_request( method = `GET` ).
    expect_status( 405 ).
    expect_no_body( ).
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_header_field( i_name  = `Allow`
                                i_value = `POST` ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD refuses_foreign_origin.
    APPEND VALUE #( name = `origin` value = `https://evil.example` ) TO headers.
    APPEND VALUE #( name = `host` value = `sap.example:44300` ) TO headers.
    given_request( ).
    expect_status( 403 ).
    expect_body( `{"jsonrpc":"2.0","id":null,"error":{"code":-32600,"message":"The origin of the request is not allowed"}}` ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD accepts_own_origin.
    APPEND VALUE #( name = `origin` value = `https://SAP.example:44300` ) TO headers.
    APPEND VALUE #( name = `host` value = `sap.example:44300` ) TO headers.
    given_request( ).
    expect_status( 200 ).
    expect_body( c_echo_answer ).
    run_and_verify( ).
  ENDMETHOD.

ENDCLASS.
