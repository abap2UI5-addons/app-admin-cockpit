"! <p class="shorttext synchronized">admin cockpit - tickets</p>
"!
"! Implement this interface in a class of your own to create a ticket for a
"! reported problem in your ticket system - found by itself, the first
"! implementer by name besides the cockpit's own. Without one, the cockpit
"! creates a Jira issue itself (z2ui5_cl_cockpit_jira) once the Settings
"! tab names a destination and a project. A class that raises is reported
"! to the user who pressed the button, nothing is saved.
INTERFACE /z2ui5/if_cockpit_ticket
  PUBLIC.

  TYPES:
    BEGIN OF ty_s_problem,
      id         TYPE string,
      created    TYPE string,
      uname      TYPE string,
      app        TYPE string,
      event      TYPE string,
      location   TYPE string,
      text       TYPE string,
      error_text TYPE string,
      actions    TYPE string,
    END OF ty_s_problem.

  TYPES:
    BEGIN OF ty_s_ticket,
      " the key of the ticket, e.g. WMS-123 - saved with the problem
      key   TYPE string,
      " a link to it, shown in the desk
      url   TYPE string,
      " why no ticket was created
      error TYPE string,
    END OF ty_s_ticket.

  "! Create the ticket of a problem.
  METHODS create
    IMPORTING
      is_problem    TYPE ty_s_problem
    RETURNING
      VALUE(result) TYPE ty_s_ticket.

ENDINTERFACE.
