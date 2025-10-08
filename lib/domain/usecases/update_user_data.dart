import 'package:rose_player/data/models/user_model.dart';
import 'package:rose_player/domain/repositories/user_repository.dart';

class UpdateUserData {
  final UserRepository repository;

  UpdateUserData(this.repository);

  Future<void> execute(UserModel user) async {
    return await repository.saveUser(user);
  }
}