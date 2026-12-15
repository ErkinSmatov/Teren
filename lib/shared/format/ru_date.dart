const _weekdays = [
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
  'Воскресенье',
];

const _monthsGenitive = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];

/// «Понедельник, 15 декабря».
String weekdayDayMonth(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${d.day} ${_monthsGenitive[d.month - 1]}';

/// «15 декабря».
String dayMonth(DateTime d) => '${d.day} ${_monthsGenitive[d.month - 1]}';
