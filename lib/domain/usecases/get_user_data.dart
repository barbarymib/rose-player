import 'package:rose_player/data/models/user_model.dart';
import 'package:rose_player/domain/repositories/user_repository.dart';

class GetUserData {
  final UserRepository repository;

  GetUserData(this.repository);

  Future<UserModel?> execute() async {
    return await repository.getUser();
  }
}