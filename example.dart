import 'dart:convert';

final class Move {
  final String name;
  final String command;
  const Move(this.name, this.command);

  factory Move.fromJson(Object? row) {
    if (row case {'name': String name, 'command': String command}) {
      if (name.isNotEmpty && command.isNotEmpty) return Move(name, command);
    }
    throw const FormatException('Invalid move');
  }
}

final class Character {
  final String name;
  final List<Move> _moves;
  Character(this.name, Iterable<Move> moves)
    : _moves = List.unmodifiable(moves);

  Iterable<Move> search(String command) =>
      _moves.where((move) => move.command == command);

  factory Character.parse(String data) {
    if (jsonDecode(data) case {'name': String name, 'moves': List moves}) {
      return Character(name, moves.map(Move.fromJson));
    }
    throw const FormatException('Invalid character');
  }
}

final class Roster {
  List<Character> _active = const [];
  List<Character> get active => _active;

  Future<void> load(List<Future<String> Function()> files) async {
    final next = <Character>[];
    for (var i = 0; i < files.length; i += 6) {
      final batch = files.skip(i).take(6);
      next.addAll(
        await Future.wait(
          batch.map((read) async => Character.parse(await read())),
        ),
      );
    }
    _active = List.unmodifiable(next);
  }
}

Future<void> main() async {
  final roster = Roster();
  const demo = '{"name":"A","moves":[{"name":"Step","command":"df+2"}]}';
  await roster.load([() async => demo]);
  print(roster.active.single.search('df+2').single.name);
  final previous = roster.active;
  try {
    await roster.load([
      for (var i = 0; i < 6; i++) () async => demo,
      () async => '{"name":"B","moves":[{}]}',
    ]);
    throw StateError('Expected the seventh file to fail');
  } on FormatException {
    if (!identical(previous, roster.active)) throw StateError('Partial update');
    print('PASS: invalid file 7 leaves the previous roster intact');
  }
}
