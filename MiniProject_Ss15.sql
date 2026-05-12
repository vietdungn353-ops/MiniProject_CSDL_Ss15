create database session15;
use session15;

create table users (
	user_id INT PRIMARY KEY AUTO_INCREMENT,
	username VARCHAR(50) UNIQUE NOT NULL,
	password VARCHAR(255) NOT NULL,
	email VARCHAR(100) UNIQUE NOT NULL,
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

create table posts (	
	post_id INT PRIMARY KEY AUTO_INCREMENT,
	user_id INT,
	content TEXT NOT NULL,
	like_count INT DEFAULT 0,
	comment_count INT DEFAULT 0,
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

	FOREIGN KEY (user_id) REFERENCES users(user_id)
);

create table comments (
	comment_id INT PRIMARY KEY AUTO_INCREMENT,
	post_id INT,
	user_id INT,
	content TEXT NOT NULL,
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

	FOREIGN KEY (post_id) REFERENCES posts(post_id),
	FOREIGN KEY (user_id) REFERENCES users(user_id)
);

create table friends (	
	friendship_id INT PRIMARY KEY AUTO_INCREMENT,
	user_id INT,
	friend_id INT,
	status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP,

	FOREIGN KEY (user_id) REFERENCES users(user_id),
	FOREIGN KEY (friend_id) REFERENCES users(user_id)
);

create table likes (	
	like_id INT PRIMARY KEY AUTO_INCREMENT,
	user_id INT,
	post_id INT,
	created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    UNIQUE ( user_id, post_id),

	FOREIGN KEY (user_id) REFERENCES users(user_id),
	FOREIGN KEY (post_id) REFERENCES posts(post_id)
);

-- Câu 1
create view view_user_info as
select user_id, username, email, created_at
from users ;

-- Câu 2
delimiter //
create procedure sp_add_user (in p_username VARCHAR(50), in p_password VARCHAR(255), in p_email VARCHAR(100))
begin
	declare v_count int ;
    
    select count(*)
    into v_count
    from users
    where username = p_username or password = p_password;
    
    if v_count > 0 then
		signal sqlstate '45000'
        set message_text = 'Lỗi: email hoặc tên tài khoản đã tồn tại';
	else 
		insert into users(username, password, email)
        values (p_username, p_password, p_email);
	end if;
end //
delimiter ;

-- Câu 3
delimiter //
create trigger tg_after_like_insert 
after insert 
on likes 
for each row
begin
	update posts set like_count = like_count + 1 where post_id = new.post_id ;
end //
delimiter ;

delimiter //
create trigger tg_after_like_insert 
after delete 
on likes 
for each row
begin
	update posts 
    set like_count =
		case 
			when like_count > 0 then like_count - 1
			else 0
		end 
	where post_id = OLD.post_id;
end //
delimiter ;

DELIMITER //
CREATE TRIGGER tg_after_comment_insert
AFTER INSERT
ON comments
FOR EACH ROW
BEGIN
    UPDATE posts
    SET comment_count = comment_count + 1
    WHERE post_id = NEW.post_id;
END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER tg_after_comment_delete
AFTER DELETE
ON comments
FOR EACH ROW
BEGIN
    UPDATE posts
    SET comment_count =
        CASE
            WHEN comment_count > 0 THEN comment_count - 1
            ELSE 0
        END
    WHERE post_id = OLD.post_id;
END //
DELIMITER ;

-- Câu 4
DELIMITER //
CREATE PROCEDURE sp_user_activity_report()
BEGIN
    SELECT u.user_id, u.username,

        COUNT(DISTINCT p.post_id) AS total_posts,
        COUNT(DISTINCT l.like_id) AS total_likes,
        COUNT(DISTINCT c.comment_id) AS total_comments

    FROM users u
    LEFT JOIN posts p
	ON u.user_id = p.user_id
    LEFT JOIN likes l
	ON u.user_id = l.user_id
    LEFT JOIN comments c
	ON u.user_id = c.user_id
    GROUP BY u.user_id, u.username;
END //
DELIMITER ;

-- Câu 5
delimiter //
create procedure sp_delete_user (in p_user_id int)
begin
	declare exit handler for sqlexception
	begin
		rollback;
	end;
    
	start transaction;
		delete from likes where user_id = p_user_id;
        delete from comments where user_id = p_user_id;
        delete from friends where user_id = p_user_id or friend_id = p_user_id;
        delete from posts where user_id = p_user_id;
		delete from users where user_id = p_user_id;
	commit;
end //
delimiter ;

-- Câu 6
DELIMITER //
CREATE TRIGGER tg_before_friend_insert
BEFORE INSERT
ON friends
FOR EACH ROW
BEGIN
    DECLARE v_count INT;

    IF NEW.user_id = NEW.friend_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Không thể tự kết bạn với chính mình';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM friends
    WHERE user_id = NEW.user_id
      AND friend_id = NEW.friend_id;

    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hai người đã là bạn hoặc đã gửi lời mời';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM friends
    WHERE user_id = NEW.friend_id
      AND friend_id = NEW.user_id;

    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Đã tồn tại lời mời kết bạn ngược chiều';
    END IF;
END //
DELIMITER ;