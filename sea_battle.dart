import 'dart:io';
import 'dart:math';

class Ship {
  final String name;
  final int size;
  final List<Point<int>> positions;
  final List<bool> hits;
  
  Ship(this.name, this.size) 
      : positions = [],
        hits = List.filled(size, false);
  
  bool get isDestroyed => hits.every((hit) => hit);
  
  void addPosition(Point<int> position) {
    positions.add(position);
  }
  
  bool hit(Point<int> position) {
    int index = positions.indexOf(position);
    if (index != -1 && !hits[index]) {
      hits[index] = true;
      return true;
    }
    return false;
  }
  
  bool contains(Point<int> position) {
    return positions.contains(position);
  }
}

class Board {
  final int size;
  final List<List<String>> grid;
  final List<Ship> ships;
  
  Board(this.size) 
      : grid = List.generate(size, (_) => List.filled(size, '~')),
        ships = [];
  
  void placeShip(Ship ship, List<Point<int>> positions) {
    for (Point<int> pos in positions) {
      if (grid[pos.x][pos.y] != '~') {
        throw Exception('Позиция занята');
      }
    }
    
    for (Point<int> pos in positions) {
      grid[pos.x][pos.y] = 'S';
      ship.addPosition(pos);
    }
    ships.add(ship);
  }
  
  bool isValidPosition(Point<int> pos) {
    return pos.x >= 0 && pos.x < size && pos.y >= 0 && pos.y < size;
  }
  
  bool canPlaceShip(List<Point<int>> positions) {
    for (Point<int> pos in positions) {
      if (!isValidPosition(pos) || grid[pos.x][pos.y] != '~') {
        return false;
      }
      
      for (int dx = -1; dx <= 1; dx++) {
        for (int dy = -1; dy <= 1; dy++) {
          Point<int> neighbor = Point(pos.x + dx, pos.y + dy);
          if (isValidPosition(neighbor) && 
              grid[neighbor.x][neighbor.y] == 'S') {
            return false;
          }
        }
      }
    }
    return true;
  }
  
  String? attack(Point<int> position) {
    if (!isValidPosition(position)) {
      return null;
    }
    
    String cell = grid[position.x][position.y];
    
    if (cell == 'S') {
      for (Ship ship in ships) {
        if (ship.hit(position)) {
          grid[position.x][position.y] = 'X';
          if (ship.isDestroyed) {
            return 'Убит';
          }
          return 'Ранен';
        }
      }
    } else if (cell == '~') {
      grid[position.x][position.y] = 'O';
      return 'Мимо';
    }
    
    return null; 
  }
  
  void display(bool showShips) {
    print('   ${List.generate(size, (i) => String.fromCharCode(65 + i)).join(' ')}');
    for (int i = 0; i < size; i++) {
      String row = '${(i + 1).toString().padLeft(2)} ';
      for (int j = 0; j < size; j++) {
        String cell = grid[i][j];
        if (!showShips && cell == 'S') {
          cell = '~';
        }
        row += '$cell ';
      }
      print(row);
    }
  }
  
  bool allShipsDestroyed() {
    return ships.every((ship) => ship.isDestroyed);
  }
  
  List<Ship> getShipsBySize(int size) {
    return ships.where((ship) => ship.size == size).toList();
  }
}

class Player {
  final String name;
  final Board board;
  final bool isBot;
  
  Player(this.name, int boardSize, {this.isBot = false}) 
      : board = Board(boardSize);
  
  void placeShips() {
    if (isBot) {
      _placeShipsBot();
    } else {
      _placeShipsHuman();
    }
  }
  
  void _placeShipsBot() {
    Random random = Random();
    List<Ship> shipsToPlace = _getShipsForBoardSize(board.size);
    
    for (Ship ship in shipsToPlace) {
      bool placed = false;
      int attempts = 0;
      
      while (!placed && attempts < 100) {
        attempts++;
        
        bool horizontal = random.nextBool();
        int x = random.nextInt(board.size);
        int y = random.nextInt(board.size);
        
        List<Point<int>> positions = [];
        for (int i = 0; i < ship.size; i++) {
          if (horizontal) {
            positions.add(Point(x, y + i));
          } else {
            positions.add(Point(x + i, y));
          }
        }
        
        if (board.canPlaceShip(positions)) {
          board.placeShip(ship, positions);
          placed = true;
        }
      }
    }
  }
  
  void _placeShipsHuman() {
    List<Ship> shipsToPlace = _getShipsForBoardSize(board.size);
    
    print('\n$name, разместите ваши корабли:');
    board.display(true);
    
    for (Ship ship in shipsToPlace) {
      bool placed = false;
      
      while (!placed) {
        print('\nРазместите ${ship.name} (размер: ${ship.size}):');
        print('Введите координаты начала (например, A1):');
        String? input = stdin.readLineSync();
        
        if (input == null || input.length < 2) {
          print('Неверный формат координат');
          continue;
        }
        
        try {
          int y = input[0].toUpperCase().codeUnitAt(0) - 65;
          int x = int.parse(input.substring(1)) - 1;
          
          print('Выберите направление (H - горизонтально, V - вертикально):');
          String? direction = stdin.readLineSync();
          
          if (direction?.toUpperCase() != 'H' && direction?.toUpperCase() != 'V') {
            print('Неверное направление');
            continue;
          }
          
          List<Point<int>> positions = [];
          for (int i = 0; i < ship.size; i++) {
            if (direction!.toUpperCase() == 'H') {
              positions.add(Point(x, y + i));
            } else {
              positions.add(Point(x + i, y));
            }
          }
          
          if (board.canPlaceShip(positions)) {
            board.placeShip(ship, positions);
            placed = true;
            board.display(true);
          } else {
            print('Нельзя разместить корабль в этом месте');
          }
        } catch (e) {
          print('Ошибка ввода координат');
        }
      }
    }
  }
  
  List<Ship> _getShipsForBoardSize(int size) {
    List<Ship> ships = [];
    
    if (size == 10) {
      ships.addAll([
        Ship('Линкор', 4),
        Ship('Крейсер', 3),
        Ship('Крейсер', 3),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
      ]);
    } else if (size == 14) {
      ships.addAll([
        Ship('Линкор', 4),
        Ship('Линкор', 4),
        Ship('Крейсер', 3),
        Ship('Крейсер', 3),
        Ship('Крейсер', 3),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
      ]);
    } else if (size == 16) {
      ships.addAll([
        Ship('Линкор', 4),
        Ship('Линкор', 4),
        Ship('Крейсер', 3),
        Ship('Крейсер', 3),
        Ship('Крейсер', 3),
        Ship('Крейсер', 3),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Эсминец', 2),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
        Ship('Катер', 1),
      ]);
    }
    
    return ships;
  }
  
  Point<int>? makeMove(Board enemyBoard) {
    if (isBot) {
      return _makeMoveBot(enemyBoard);
    } else {
      return _makeMoveHuman(enemyBoard);
    }
  }
  
  Point<int>? _makeMoveBot(Board enemyBoard) {
    Random random = Random();
    int attempts = 0;
    
    while (attempts < 1000) {
      int x = random.nextInt(enemyBoard.size);
      int y = random.nextInt(enemyBoard.size);
      Point<int> position = Point(x, y);
      
      String? result = enemyBoard.attack(position);
      if (result != null) {
        return position;
      }
      attempts++;
    }
    
    return null;
  }
  
  Point<int>? _makeMoveHuman(Board enemyBoard) {
    while (true) {
      print('\n$name, ваш ход. Введите координаты для атаки (например, A1):');
      String? input = stdin.readLineSync();
      
      if (input == null || input.length < 2) {
        print('Неверный формат координат');
        continue;
      }
      
      try {
        int y = input[0].toUpperCase().codeUnitAt(0) - 65;
        int x = int.parse(input.substring(1)) - 1;
        Point<int> position = Point(x, y);
        
        String? result = enemyBoard.attack(position);
        if (result != null) {
          return position;
        } else {
          print('Вы уже стреляли в эту клетку');
        }
      } catch (e) {
        print('Ошибка ввода координат');
      }
    }
  }
}

class SeaBattleGame {
  Player? player1;
  Player? player2;
  int boardSize = 10;
  
  void start() {
    print('=== МОРСКОЙ БОЙ ===\n');
    
    _selectGameMode();
    _selectBoardSize();
    _createPlayers();
    _placeShips();
    _playGame();
  }
  
  void _selectGameMode() {
    print('Выберите режим игры:');
    print('1. Игрок против игрока');
    print('2. Игрок против бота');
    
    while (true) {
      String? input = stdin.readLineSync();
      if (input == '1') {
        break;
      } else if (input == '2') {
        break;
      } else {
        print('Выберите 1 или 2');
      }
    }
  }
  
  void _selectBoardSize() {
    print('\nВыберите размер поля:');
    print('1. 10x10 (стандартное)');
    print('2. 14x14 (среднее)');
    print('3. 16x16 (большое)');
    
    while (true) {
      String? input = stdin.readLineSync();
      if (input == '1') {
        boardSize = 10;
        break;
      } else if (input == '2') {
        boardSize = 14;
        break;
      } else if (input == '3') {
        boardSize = 16;
        break;
      } else {
        print('Выберите 1, 2 или 3');
      }
    }
  }
  
  void _createPlayers() {
    print('\nВведите имя первого игрока:');
    String? name1 = stdin.readLineSync();
    player1 = Player(name1 ?? 'Игрок 1', boardSize);
    
    print('Введите имя второго игрока (или оставьте пустым для игры с ботом):');
    String? name2 = stdin.readLineSync();
    
    if (name2 == null || name2.trim().isEmpty) {
      player2 = Player('Бот', boardSize, isBot: true);
    } else {
      player2 = Player(name2, boardSize);
    }
  }
  
  void _placeShips() {
    player1!.placeShips();
    _clearConsole();
    player2!.placeShips();
    _clearConsole();
  }
  
  void _playGame() {
    Player currentPlayer = player1!;
    Player otherPlayer = player2!;
    
    while (true) {
      _clearConsole();
      print('=== ХОД ${currentPlayer.name} ===\n');
      
      print('Ваше поле:');
      currentPlayer.board.display(true);
      
      print('\nПоле противника:');
      otherPlayer.board.display(false);
      
      Point<int>? move = currentPlayer.makeMove(otherPlayer.board);
      
      if (move != null) {
        String? result = otherPlayer.board.attack(move!);
        print('\nРезультат: $result');
        
        if (otherPlayer.board.allShipsDestroyed()) {
          _clearConsole();
          print('🎉 ПОЗДРАВЛЯЕМ! ${currentPlayer.name} ПОБЕДИЛ! 🎉');
          break;
        }
        
        if (result == 'Ранен' || result == 'Убит') {
          print('Вы попали! Ходите еще раз.');
          sleep(Duration(seconds: 2));
          continue;
        }
      }
      
      Player temp = currentPlayer;
      currentPlayer = otherPlayer;
      otherPlayer = temp;
      
      print('\nНажмите Enter для передачи хода...');
      stdin.readLineSync();
    }
  }
  
  void _clearConsole() {
    print('\x1B[2J\x1B[0;0H');
  }
}

void main() {
  SeaBattleGame game = SeaBattleGame();
  game.start();
}
