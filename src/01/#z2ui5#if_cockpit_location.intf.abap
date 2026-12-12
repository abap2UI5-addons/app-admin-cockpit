"! <p class="shorttext synchronized">admin cockpit - location names</p>
"!
"! Implement this interface in a class of your own to name the locations
"! the cockpit records - a warehouse, a plant, a site. The cockpit reads the
"! location of a session from the attribute of the app the Settings tab
"! names (for example MV_LGNUM) and shows it as it is; with such a class it
"! shows the name next to it, and the class may map a value to another
"! location key. Found by itself, the first implementer by name, like the
"! user exit. A class that raises is ignored.
INTERFACE /z2ui5/if_cockpit_location
  PUBLIC.

  "! The location a value of the attribute stands for - return val itself
  "! when it needs no mapping, empty to record none.
  "! @parameter val | the value of the attribute, upper case
  "! @parameter app | the app class it was read from
  METHODS get_location
    IMPORTING
      val           TYPE string
      app           TYPE string
    RETURNING
      VALUE(result) TYPE string.

  "! The name of a location, shown next to it - empty when there is none.
  METHODS get_text
    IMPORTING
      location      TYPE string
    RETURNING
      VALUE(result) TYPE string.

ENDINTERFACE.
