type t = {
  forward : bool;
  backward : bool;
  strafe_left : bool;
  strafe_right : bool;
  turn_left : bool;
  turn_right : bool;
  fire : bool;
  pistol : bool;
  cutlass : bool;
  swap : bool;
  look : float;
}

let none =
  {
    forward = false;
    backward = false;
    strafe_left = false;
    strafe_right = false;
    turn_left = false;
    turn_right = false;
    fire = false;
    pistol = false;
    cutlass = false;
    swap = false;
    look = 0.;
  }
