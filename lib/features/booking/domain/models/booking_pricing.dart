/// Le tarif weekend s'applique à toute réservation débutant du vendredi
/// au dimanche inclus.
bool isWeekendBookingDate(DateTime date) => date.weekday >= DateTime.friday;
