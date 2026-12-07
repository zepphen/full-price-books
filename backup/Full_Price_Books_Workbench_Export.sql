CREATE DATABASE  IF NOT EXISTS `fullpriceb_b2fa154212_database` /*!40100 DEFAULT CHARACTER SET utf8mb3 */ /*!80016 DEFAULT ENCRYPTION='N' */;
USE `fullpriceb_b2fa154212_database`;
-- MySQL dump 10.13  Distrib 8.0.46, for macos15 (arm64)
--
-- Host: fullpriceb-b2fa154212-wpdbserver.mysql.database.azure.com    Database: fullpriceb_b2fa154212_database
-- ------------------------------------------------------
-- Server version	8.0.46-azure

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `authors`
--

DROP TABLE IF EXISTS `authors`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authors` (
  `author_id` int NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  PRIMARY KEY (`author_id`)
) ENGINE=InnoDB AUTO_INCREMENT=41 DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authors`
--

LOCK TABLES `authors` WRITE;
/*!40000 ALTER TABLE `authors` DISABLE KEYS */;
INSERT INTO `authors` VALUES (1,'Agatha','Christie'),(2,'Terry','Pratchett'),(3,'Neil','Gaiman'),(4,'Jojo','Moyes'),(5,'Michelle','Obama'),(6,'Stieg','Larsson'),(7,'Gillian','Flynn'),(8,'Ernest','Cline'),(9,'Orson Scott','Card'),(10,'Frank','Herbert'),(11,'Carol S.','Dweck'),(12,'Walter','Isaacson'),(13,'Isaac','Asimov'),(14,'Dan','Brown'),(15,'Diana','Gabaldon'),(16,'John','Grisham'),(17,'Ursula K.','Le Guin'),(18,'J. R. R.','Tolkien'),(19,'Brandon','Sanderson'),(20,'Charles','Duhigg'),(21,'Patrick','Rothfuss'),(22,'Michael','Connelly'),(23,'Stephen R.','Covey'),(24,'Andy','Weir'),(25,'Bonnie','Garmus'),(26,'Ken','Follett'),(27,'Alex','Michaelides'),(28,'Sarah J.','Maas'),(29,'Kristin','Hannah'),(30,'Cal','Newport'),(31,'Colleen','Hoover'),(32,'David','McCullough'),(33,'Anthony','Doerr'),(34,'Nicholas','Sparks'),(35,'Khaled','Hosseini'),(36,'Dale','Carnegie'),(37,'Tara','Westover'),(38,'James','Clear'),(39,'Jane','Austen'),(40,'Jennette','McCurdy');
/*!40000 ALTER TABLE `authors` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `book_authors`
--

DROP TABLE IF EXISTS `book_authors`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `book_authors` (
  `author_id` int NOT NULL,
  `isbn` varchar(13) NOT NULL,
  PRIMARY KEY (`author_id`,`isbn`),
  KEY `fk_book_authors_inventory` (`isbn`),
  CONSTRAINT `fk_book_authors_authors` FOREIGN KEY (`author_id`) REFERENCES `authors` (`author_id`),
  CONSTRAINT `fk_book_authors_inventory` FOREIGN KEY (`isbn`) REFERENCES `inventory` (`isbn`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `book_authors`
--

LOCK TABLES `book_authors` WRITE;
/*!40000 ALTER TABLE `book_authors` DISABLE KEYS */;
INSERT INTO `book_authors` VALUES (1,'9780006167242'),(1,'9780007136834'),(1,'9780061753824'),(2,'9780061991127'),(3,'9780061991127'),(4,'9780141969183'),(5,'9780241444153'),(6,'9780307272119'),(7,'9780307588388'),(8,'9780307887450'),(9,'9780312854027'),(10,'9780340822548'),(11,'9780345472328'),(12,'9780349140438'),(13,'9780385050470'),(14,'9780385504218'),(15,'9780385699143'),(16,'9780440211457'),(16,'9780440221470'),(17,'9780441478125'),(18,'9780547951973'),(17,'9780553262506'),(19,'9780575097384'),(20,'9780679603856'),(12,'9780743264747'),(14,'9780743412391'),(21,'9780756413712'),(22,'9780759514713'),(23,'9780795336409'),(24,'9780804139021'),(25,'9780857528124'),(26,'9781101442197'),(27,'9781250301710'),(28,'9781408834947'),(19,'9781429914567'),(29,'9781447283065'),(30,'9781455586660'),(31,'9781471154638'),(32,'9781476728766'),(31,'9781501110375'),(33,'9781501173219'),(28,'9781526634450'),(24,'9781529100624'),(34,'9781568652429'),(35,'9781594489600'),(36,'9781607962175'),(22,'9781742371603'),(37,'9781786330512'),(38,'9781804225783'),(39,'9781853260001'),(39,'9781904633006'),(40,'9781982185831');
/*!40000 ALTER TABLE `book_authors` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `book_genres`
--

DROP TABLE IF EXISTS `book_genres`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `book_genres` (
  `genre_id` int NOT NULL,
  `isbn` varchar(13) NOT NULL,
  PRIMARY KEY (`genre_id`,`isbn`),
  KEY `fk_book_genres_inventory` (`isbn`),
  CONSTRAINT `fk_book_genres_genres` FOREIGN KEY (`genre_id`) REFERENCES `genres` (`genre_id`),
  CONSTRAINT `fk_book_genres_inventory` FOREIGN KEY (`isbn`) REFERENCES `inventory` (`isbn`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `book_genres`
--

LOCK TABLES `book_genres` WRITE;
/*!40000 ALTER TABLE `book_genres` DISABLE KEYS */;
INSERT INTO `book_genres` VALUES (3,'9780006167242'),(3,'9780007136834'),(3,'9780061753824'),(2,'9780061991127'),(5,'9780141969183'),(7,'9780241444153'),(3,'9780307272119'),(4,'9780307272119'),(3,'9780307588388'),(4,'9780307588388'),(1,'9780307887450'),(4,'9780307887450'),(1,'9780312854027'),(1,'9780340822548'),(8,'9780345472328'),(7,'9780349140438'),(1,'9780385050470'),(3,'9780385504218'),(4,'9780385504218'),(5,'9780385699143'),(6,'9780385699143'),(4,'9780440211457'),(4,'9780440221470'),(1,'9780441478125'),(2,'9780547951973'),(2,'9780553262506'),(2,'9780575097384'),(8,'9780679603856'),(7,'9780743264747'),(4,'9780743412391'),(2,'9780756413712'),(3,'9780759514713'),(4,'9780759514713'),(8,'9780795336409'),(1,'9780804139021'),(6,'9780857528124'),(6,'9781101442197'),(3,'9781250301710'),(4,'9781250301710'),(2,'9781408834947'),(5,'9781408834947'),(2,'9781429914567'),(6,'9781447283065'),(8,'9781455586660'),(5,'9781471154638'),(7,'9781476728766'),(5,'9781501110375'),(6,'9781501173219'),(2,'9781526634450'),(1,'9781529100624'),(5,'9781568652429'),(6,'9781594489600'),(8,'9781607962175'),(3,'9781742371603'),(7,'9781786330512'),(8,'9781804225783'),(5,'9781853260001'),(5,'9781904633006'),(7,'9781982185831');
/*!40000 ALTER TABLE `book_genres` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `customers`
--

DROP TABLE IF EXISTS `customers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `customers` (
  `customer_id` int NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `address` varchar(100) NOT NULL,
  `country` varchar(50) NOT NULL,
  `birth_date` date DEFAULT NULL,
  `sign_up_date` date NOT NULL DEFAULT (curdate()),
  PRIMARY KEY (`customer_id`)
) ENGINE=InnoDB AUTO_INCREMENT=41 DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `customers`
--

LOCK TABLES `customers` WRITE;
/*!40000 ALTER TABLE `customers` DISABLE KEYS */;
INSERT INTO `customers` VALUES (1,'Tyler','Hernandez','9564 Babcock Rd, San Antonio, TX 78249','USA','2004-01-08','2023-05-28'),(2,'Hassan','Thompson','4802 Westheimer Rd, Houston, TX 77006','USA','1958-02-09','2023-05-30'),(3,'Hannah','Murphy','159 Av. Eugenio Garza Sada, Monterrey, NL 64849','Mexico','1980-11-07','2023-06-25'),(4,'Elena','Wilson','4562 Ross Ave, Dallas, TX 75201','USA','1981-06-03','2023-08-07'),(5,'Andre','Clark','1623 McCullough Ave, San Antonio, TX 78212','USA','2001-03-05','2023-08-12'),(6,'Emily','Sato','765 W Broadway, Vancouver, BC V5Z 1J8','Canada','1993-12-27','2023-08-27'),(7,'Kenji','Martinez','125 Congress Ave, Austin, TX 78701','USA','1972-04-05','2023-09-16'),(8,'Aaron','Morales','121 Robson St, Vancouver, BC V6E 1C3','Canada','1992-09-28','2023-09-29'),(9,'Lily','Anderson','4334 S Lamar Blvd, Austin, TX 78704','USA','1974-02-14','2024-01-01'),(10,'Nadia','Brown','725 Av. Constitucion, Monterrey, NL 64000','Mexico','1955-03-30','2024-01-23'),(11,'Owen','Nguyen','699 Ponce de Leon Ave NE, Atlanta, GA 30308','USA','1972-05-18','2024-02-10'),(12,'Priya','Rodriguez','41 Yonge St, Toronto, ON M4Y 1X5','Canada','1972-12-30','2024-02-10'),(13,'Ryan','Sato','936 Av. Constitucion, Monterrey, NL 64000','Mexico','2006-06-04','2024-02-19'),(14,'Noah','Gonzalez','9469 Westheimer Rd, Houston, TX 77006','USA','1965-02-24','2024-02-27'),(15,'James','Torres','2020 Westheimer Rd, Houston, TX 77006','USA','1974-07-02','2024-04-27'),(16,'Aisha','Torres','982 Broadway, San Antonio, TX 78209','USA','1980-02-12','2024-05-10'),(17,'Sara','Flores','1395 Ponce de Leon Ave NE, Atlanta, GA 30308','USA',NULL,'2024-07-16'),(18,'Mei','Nguyen','5324 S Lamar Blvd, Austin, TX 78704','USA','1957-05-18','2024-09-03'),(19,'Omar','Kim','1335 Congress Ave, Austin, TX 78701','USA',NULL,'2024-09-05'),(20,'Rachel','Johnson','1251 Robson St, Vancouver, BC V6E 1C3','Canada','1980-07-18','2024-09-20'),(21,'Daniel','Thompson','5634 Congress Ave, Austin, TX 78701','USA','1960-10-16','2024-10-05'),(22,'Lucas','Davis','1813 Greenville Ave, Dallas, TX 75206','USA','1991-01-29','2024-11-11'),(23,'Jamal','Wright','6184 Babcock Rd, San Antonio, TX 78249','USA','1981-12-18','2024-11-19'),(24,'Fatima','Anderson','111 Yonge St, Toronto, ON M4Y 1X5','Canada',NULL,'2024-12-02'),(25,'Mateo','Hernandez','647 Yonge St, Toronto, ON M4Y 1X5','Canada','2002-02-09','2025-01-19'),(26,'Maria','Lopez','6403 Congress Ave, Austin, TX 78701','USA','1990-04-22','2025-01-21'),(27,'Victor','Garcia','163 McCullough Ave, San Antonio, TX 78212','USA','1987-01-02','2025-04-04'),(28,'Marcus','Kim','6183 McCullough Ave, San Antonio, TX 78212','USA','1985-09-03','2025-04-20'),(29,'Grace','Garcia','5056 McCullough Ave, San Antonio, TX 78212','USA',NULL,'2025-06-10'),(30,'Zoe','Ramirez','8376 S Lamar Blvd, Austin, TX 78704','USA',NULL,'2025-06-19'),(31,'Ethan','Wright','1368 Westheimer Rd, Houston, TX 77006','USA','2004-11-05','2025-07-19'),(32,'Diego','Khan','3317 Main Ave, San Antonio, TX 78205','USA','1961-03-30','2026-01-01'),(33,'Leah','Castillo','168 Camden Road, London NW1 9LS','United Kingdom','1969-10-12','2026-01-31'),(34,'Isaiah','Davis','2756 Ross Ave, Dallas, TX 75201','USA','1968-07-14','2026-02-02'),(35,'Olivia','Morales','1971 McCullough Ave, San Antonio, TX 78212','USA','1970-08-14','2026-02-20'),(36,'Camila','Chen','8223 Maple Ave, Dallas, TX 75204','USA','1984-09-24','2026-04-08'),(37,'Sofia','Khan','773 Av. Constitucion, Monterrey, NL 64000','Mexico',NULL,'2026-07-22'),(38,'Chloe','Brown','379 Broadway, San Antonio, TX 78209','USA','1987-02-23','2026-08-20'),(39,'Valeria','Bennett','9664 Westheimer Rd, Houston, TX 77006','USA',NULL,'2026-09-04'),(40,'Samuel','Johnson','9442 Montrose Blvd, Houston, TX 77019','USA','1965-06-22','2026-09-05');
/*!40000 ALTER TABLE `customers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `genres`
--

DROP TABLE IF EXISTS `genres`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `genres` (
  `genre_id` int NOT NULL AUTO_INCREMENT,
  `genre_name` varchar(50) NOT NULL,
  `genre_description` varchar(200) NOT NULL,
  PRIMARY KEY (`genre_id`),
  UNIQUE KEY `uq_genres_genre_name` (`genre_name`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `genres`
--

LOCK TABLES `genres` WRITE;
/*!40000 ALTER TABLE `genres` DISABLE KEYS */;
INSERT INTO `genres` VALUES (1,'Science Fiction','Speculative stories built on science and technology, from space travel to artificial intelligence.'),(2,'Fantasy','Stories set in imagined worlds with magic, mythical creatures, and epic quests.'),(3,'Mystery','Crime and detective fiction centered on solving a puzzle, usually a murder.'),(4,'Thriller','Fast-paced, high-stakes fiction built around danger, suspense, and conspiracy.'),(5,'Romance','Fiction focused on a central love story with an emotionally satisfying ending.'),(6,'Historical Fiction','Novels set in a real past era, blending historical events with invented characters.'),(7,'Biography','True accounts of real people\'s lives, written by themselves or others.'),(8,'Self-Help','Practical nonfiction aimed at personal growth, habits, productivity, and wellbeing.');
/*!40000 ALTER TABLE `genres` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `inventory`
--

DROP TABLE IF EXISTS `inventory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `inventory` (
  `isbn` varchar(13) NOT NULL,
  `publisher_id` int NOT NULL,
  `book_name` varchar(50) NOT NULL,
  `release_date` date NOT NULL,
  `buy_price` decimal(6,2) NOT NULL,
  `stock` int NOT NULL DEFAULT '0',
  `average_rating` decimal(2,1) NOT NULL DEFAULT '1.0',
  `review_count` int NOT NULL DEFAULT '0',
  PRIMARY KEY (`isbn`),
  KEY `fk_inventory_publishers` (`publisher_id`),
  CONSTRAINT `fk_inventory_publishers` FOREIGN KEY (`publisher_id`) REFERENCES `publishers` (`publisher_id`),
  CONSTRAINT `chk_inventory_average_rating` CHECK (((`average_rating` >= 1) and (`average_rating` <= 5))),
  CONSTRAINT `chk_inventory_buy_price` CHECK ((`buy_price` >= 0)),
  CONSTRAINT `chk_inventory_review_count` CHECK ((`review_count` >= 0)),
  CONSTRAINT `chk_inventory_stock` CHECK ((`stock` >= 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `inventory`
--

LOCK TABLES `inventory` WRITE;
/*!40000 ALTER TABLE `inventory` DISABLE KEYS */;
INSERT INTO `inventory` VALUES ('9780006167242',1,'The ABC Murders','1993-01-01',12.99,57,3.9,62),('9780007136834',2,'And Then There Were None','2003-01-01',29.99,40,3.8,68),('9780061753824',1,'Murder on the Orient Express','2003-10-28',4.99,46,3.8,198),('9780061991127',1,'Good Omens','2011-06-28',7.99,42,4.2,26),('9780141969183',3,'Me Before You','2012-01-02',27.99,23,4.0,40),('9780241444153',4,'Becoming','2019-11-19',29.99,32,4.6,320),('9780307272119',5,'The Girl with the Dragon Tattoo','2008-09-16',6.99,56,4.0,353),('9780307588388',6,'Gone Girl','2012-06-05',11.99,53,3.5,150),('9780307887450',6,'Ready Player One','2011-08-16',9.99,34,4.5,306),('9780312854027',7,'Ender\'s Game','1992-01-01',16.99,10,4.0,484),('9780340822548',8,'Dune','2001-06-22',9.99,0,4.2,78),('9780345472328',6,'Mindset','2007-12-26',14.99,55,3.4,313),('9780349140438',9,'Steve Jobs','2015-01-27',12.99,47,4.4,430),('9780385050470',10,'Foundation','1951-01-01',19.99,21,4.5,130),('9780385504218',11,'The Da Vinci Code','2003-03-18',9.99,55,4.0,690),('9780385699143',12,'Outlander','1991-06-01',9.99,33,3.7,17),('9780440211457',13,'The Firm','1992-01-01',24.99,50,3.4,56),('9780440221470',13,'The Runaway Jury','1997-01-01',14.99,54,4.0,304),('9780441478125',3,'The Left Hand of Darkness','1987-03-15',24.99,35,4.5,31),('9780547951973',1,'The Hobbit','2012-02-15',11.99,48,4.5,142),('9780553262506',14,'A Wizard of Earthsea','1968-01-01',29.99,35,4.6,36),('9780575097384',15,'The Way of Kings','2010-12-30',16.99,18,4.5,23),('9780679603856',16,'The Power of Habit','2012-02-28',10.99,0,4.0,57),('9780743264747',17,'Einstein: His Life and Universe','2008-05-13',17.99,32,4.2,52),('9780743412391',17,'Angels & Demons','2005-05-03',9.99,14,4.0,237),('9780756413712',3,'The Name of the Wind','2017-10-03',9.99,6,3.9,138),('9780759514713',18,'The Lincoln Lawyer','2005-10-01',9.99,45,4.5,12),('9780795336409',19,'The 7 Habits of Highly Effective People','2013-11-15',27.99,23,3.4,378),('9780804139021',6,'The Martian','2014-02-11',9.99,43,4.0,113),('9780857528124',20,'Lessons in Chemistry','2022-04-05',22.99,45,4.4,332),('9781101442197',3,'The Pillars of the Earth','2010-06-29',10.99,57,4.0,27),('9781250301710',21,'The Silent Patient','2019-02-05',12.99,47,4.0,10),('9781408834947',22,'Crown of Midnight','2013-01-01',12.99,30,4.1,248),('9781429914567',23,'Mistborn: The Final Empire','2010-04-01',9.99,18,4.5,76),('9781447283065',24,'The Nightingale','2015-01-29',16.99,21,4.1,88),('9781455586660',25,'Deep Work','2016-01-05',9.99,2,3.7,166),('9781471154638',17,'November 9','2015-11-10',22.99,11,4.0,62),('9781476728766',17,'The Wright Brothers','2015-05-05',14.99,31,4.5,32),('9781501110375',17,'It Ends with Us','2016-08-02',11.99,41,4.2,387),('9781501173219',17,'All the Light We Cannot See','2017-04-04',24.99,55,4.5,48),('9781526634450',26,'Throne of Glass','2020-10-01',19.99,44,4.1,61),('9781529100624',27,'Project Hail Mary','2021-01-01',17.99,19,4.7,45),('9781568652429',28,'The Notebook','1996-12-01',22.99,45,3.9,17),('9781594489600',29,'The Kite Runner','2007-01-01',18.99,37,4.4,76),('9781607962175',30,'How to Win Friends and Influence People','2010-06-01',14.99,47,3.8,58),('9781742371603',31,'The Black Echo','2009-01-01',17.99,52,3.6,338),('9781786330512',32,'Educated','2018-02-15',27.99,24,4.2,161),('9781804225783',33,'Atomic Habits','2018-10-16',12.99,53,4.3,1056),('9781853260001',34,'Pride and Prejudice','1992-01-01',12.99,38,4.1,49),('9781904633006',35,'Emma','2003-01-01',9.99,39,3.8,102),('9781982185831',17,'I\'m Glad My Mom Died','2025-11-18',9.99,17,4.1,23);
/*!40000 ALTER TABLE `inventory` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 */ /*!50003 TRIGGER `trg_inventory_after_update` AFTER UPDATE ON `inventory` FOR EACH ROW BEGIN
    IF OLD.buy_price <> NEW.buy_price THEN
        INSERT INTO price_history (isbn, old_price, new_price)
        VALUES (NEW.isbn, OLD.buy_price, NEW.buy_price);
    END IF;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `order_details`
--

DROP TABLE IF EXISTS `order_details`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `order_details` (
  `order_id` int NOT NULL,
  `isbn` varchar(13) NOT NULL,
  `quantity` int NOT NULL,
  PRIMARY KEY (`order_id`,`isbn`),
  KEY `fk_order_details_inventory` (`isbn`),
  CONSTRAINT `fk_order_details_inventory` FOREIGN KEY (`isbn`) REFERENCES `inventory` (`isbn`),
  CONSTRAINT `fk_order_details_orders` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`),
  CONSTRAINT `chk_order_details_quantity` CHECK ((`quantity` > 0))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `order_details`
--

LOCK TABLES `order_details` WRITE;
/*!40000 ALTER TABLE `order_details` DISABLE KEYS */;
INSERT INTO `order_details` VALUES (1,'9780349140438',2),(1,'9781447283065',1),(2,'9780743264747',1),(3,'9780756413712',2),(4,'9780345472328',2),(4,'9780743264747',2),(5,'9780141969183',2),(5,'9780756413712',1),(6,'9780061753824',1),(6,'9780241444153',1),(7,'9780061991127',1),(7,'9780547951973',1),(7,'9781568652429',1),(7,'9781594489600',1),(8,'9780440221470',1),(8,'9780547951973',1),(8,'9780756413712',1),(9,'9780307887450',1),(9,'9780857528124',1),(10,'9780312854027',1),(10,'9780440211457',1),(11,'9781529100624',1),(12,'9780440221470',1),(13,'9780553262506',2),(13,'9781529100624',2),(14,'9781447283065',1),(15,'9780241444153',2),(15,'9780553262506',2),(15,'9780756413712',1),(16,'9780553262506',1),(16,'9781568652429',1),(17,'9781568652429',1),(18,'9781529100624',1),(19,'9781447283065',2),(20,'9780241444153',1),(20,'9781742371603',2),(21,'9781250301710',1),(21,'9781853260001',1),(22,'9781853260001',3),(23,'9780312854027',1),(23,'9780857528124',2),(23,'9781804225783',1),(24,'9781529100624',1),(25,'9781101442197',1),(26,'9781529100624',1),(27,'9780345472328',1),(28,'9781501173219',3),(29,'9780340822548',1),(29,'9780679603856',2),(29,'9780756413712',1),(29,'9781447283065',1),(30,'9780385699143',1),(30,'9781447283065',2),(31,'9780241444153',1),(31,'9781447283065',3),(31,'9781476728766',1),(31,'9781742371603',1),(32,'9780007136834',2),(33,'9780307887450',1),(33,'9781904633006',3),(34,'9780440221470',2),(34,'9781607962175',2),(35,'9780756413712',1),(36,'9780007136834',3),(36,'9780061991127',2),(37,'9781853260001',1),(38,'9780440221470',1),(38,'9781471154638',3),(39,'9780241444153',1),(39,'9780340822548',2),(40,'9781447283065',2),(41,'9780061991127',3),(41,'9780349140438',3),(41,'9781501173219',1),(42,'9780061753824',1),(42,'9780553262506',1),(42,'9781447283065',1),(43,'9780349140438',2),(43,'9780440211457',1),(44,'9780440211457',1),(44,'9781607962175',2),(45,'9780307588388',2),(45,'9780312854027',1),(46,'9780756413712',2),(46,'9781471154638',1),(46,'9781529100624',1),(46,'9781904633006',2),(47,'9780345472328',1),(47,'9780553262506',1),(48,'9780857528124',2),(49,'9781429914567',1),(50,'9780440221470',1),(50,'9781568652429',1),(50,'9781594489600',2),(51,'9780061991127',1),(51,'9780440211457',1),(52,'9781804225783',2),(53,'9781501110375',1),(54,'9780679603856',2),(55,'9780007136834',2),(55,'9780440211457',1),(56,'9780743412391',1),(57,'9781429914567',1),(58,'9780241444153',1),(58,'9781568652429',2),(59,'9780385699143',1),(60,'9781447283065',2),(60,'9781853260001',1),(61,'9780061753824',1),(62,'9780241444153',1),(63,'9781455586660',1),(64,'9781742371603',1),(65,'9780061753824',2),(65,'9780804139021',1),(65,'9781982185831',1),(66,'9780007136834',2),(67,'9780349140438',1),(68,'9781568652429',1),(69,'9781408834947',1),(70,'9781526634450',1),(70,'9781904633006',1),(71,'9781742371603',1),(72,'9780061753824',3),(72,'9780547951973',2),(72,'9780795336409',2),(73,'9781529100624',1),(74,'9781529100624',1),(74,'9781568652429',1),(75,'9780440211457',1),(75,'9780795336409',1),(76,'9780756413712',1),(77,'9780061991127',1),(77,'9780312854027',2),(78,'9780756413712',1),(78,'9781568652429',2),(78,'9781607962175',2),(79,'9780349140438',1);
/*!40000 ALTER TABLE `order_details` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 */ /*!50003 TRIGGER `trg_order_details_before_insert` BEFORE INSERT ON `order_details` FOR EACH ROW BEGIN
    DECLARE v_in_stock INT;

    -- A line item must order at least one copy
    IF NEW.quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Order quantity must be at least 1.';
    END IF;

    -- Look up how many copies of this book we currently have
    SELECT stock INTO v_in_stock
    FROM inventory
    WHERE isbn = NEW.isbn;

    -- Block the sale if it would oversell
    IF v_in_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Not enough copies in stock to fill this order.';
    END IF;

    -- Sale is valid: take the copies out of inventory
    UPDATE inventory
    SET stock = stock - NEW.quantity
    WHERE isbn = NEW.isbn;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 */ /*!50003 TRIGGER `trg_order_details_after_delete` AFTER DELETE ON `order_details` FOR EACH ROW BEGIN
    UPDATE inventory
    SET stock = stock + OLD.quantity
    WHERE isbn = OLD.isbn;
END */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `orders`
--

DROP TABLE IF EXISTS `orders`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `orders` (
  `order_id` int NOT NULL AUTO_INCREMENT,
  `customer_id` int NOT NULL,
  `purchase_date` date NOT NULL DEFAULT (curdate()),
  PRIMARY KEY (`order_id`),
  KEY `fk_orders_customers` (`customer_id`),
  CONSTRAINT `fk_orders_customers` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`customer_id`)
) ENGINE=InnoDB AUTO_INCREMENT=83 DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `orders`
--

LOCK TABLES `orders` WRITE;
/*!40000 ALTER TABLE `orders` DISABLE KEYS */;
INSERT INTO `orders` VALUES (1,2,'2023-06-07'),(2,3,'2023-06-26'),(3,1,'2023-07-03'),(4,3,'2023-08-14'),(5,6,'2023-09-02'),(6,4,'2023-09-05'),(7,5,'2023-09-16'),(8,6,'2023-09-16'),(9,7,'2023-09-17'),(10,8,'2023-11-08'),(11,7,'2023-11-15'),(12,6,'2023-12-04'),(13,8,'2023-12-27'),(14,9,'2024-01-05'),(15,10,'2024-02-18'),(16,4,'2024-02-19'),(17,13,'2024-03-04'),(18,12,'2024-03-07'),(19,9,'2024-03-26'),(20,14,'2024-03-30'),(21,3,'2024-05-04'),(22,15,'2024-05-08'),(23,10,'2024-05-16'),(24,16,'2024-05-27'),(25,6,'2024-06-01'),(26,17,'2024-07-30'),(27,13,'2024-08-16'),(28,17,'2024-08-27'),(29,19,'2024-09-07'),(30,18,'2024-09-10'),(31,15,'2024-09-26'),(32,21,'2024-10-06'),(33,20,'2024-11-04'),(34,22,'2024-11-20'),(35,23,'2024-12-13'),(36,24,'2025-01-04'),(37,1,'2025-01-13'),(38,15,'2025-02-04'),(39,26,'2025-02-19'),(40,25,'2025-02-27'),(41,25,'2025-03-06'),(42,13,'2025-04-03'),(43,27,'2025-04-10'),(44,22,'2025-04-17'),(45,26,'2025-05-08'),(46,28,'2025-05-26'),(47,28,'2025-06-04'),(48,24,'2025-06-09'),(49,7,'2025-06-10'),(50,29,'2025-06-10'),(51,18,'2025-07-22'),(52,30,'2025-07-24'),(53,19,'2025-07-30'),(54,26,'2025-08-09'),(55,31,'2025-08-13'),(56,25,'2025-08-17'),(57,19,'2025-08-19'),(58,30,'2025-08-19'),(59,6,'2025-09-05'),(60,27,'2025-09-11'),(61,25,'2025-10-11'),(62,7,'2025-10-14'),(63,30,'2025-10-21'),(64,31,'2025-11-17'),(65,32,'2026-02-09'),(66,34,'2026-02-21'),(67,33,'2026-02-24'),(68,35,'2026-03-16'),(69,35,'2026-04-01'),(70,32,'2026-04-03'),(71,26,'2026-04-07'),(72,36,'2026-05-22'),(73,34,'2026-05-29'),(74,37,'2026-08-11'),(75,32,'2026-08-29'),(76,39,'2026-09-14'),(77,38,'2026-09-17'),(78,32,'2026-10-09'),(79,34,'2026-10-29');
/*!40000 ALTER TABLE `orders` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `price_history`
--

DROP TABLE IF EXISTS `price_history`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `price_history` (
  `history_id` int NOT NULL AUTO_INCREMENT,
  `isbn` varchar(13) NOT NULL,
  `old_price` decimal(6,2) NOT NULL,
  `new_price` decimal(6,2) NOT NULL,
  `changed_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`history_id`),
  KEY `fk_price_history_inventory` (`isbn`),
  CONSTRAINT `fk_price_history_inventory` FOREIGN KEY (`isbn`) REFERENCES `inventory` (`isbn`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `price_history`
--

LOCK TABLES `price_history` WRITE;
/*!40000 ALTER TABLE `price_history` DISABLE KEYS */;
INSERT INTO `price_history` VALUES (1,'9780006167242',12.99,14.99,'2026-11-26 03:13:02'),(2,'9780006167242',14.99,12.99,'2026-11-26 03:13:03');
/*!40000 ALTER TABLE `price_history` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `publishers`
--

DROP TABLE IF EXISTS `publishers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `publishers` (
  `publisher_id` int NOT NULL AUTO_INCREMENT,
  `publisher_name` varchar(50) NOT NULL,
  PRIMARY KEY (`publisher_id`)
) ENGINE=InnoDB AUTO_INCREMENT=36 DEFAULT CHARSET=utf8mb3;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `publishers`
--

LOCK TABLES `publishers` WRITE;
/*!40000 ALTER TABLE `publishers` DISABLE KEYS */;
INSERT INTO `publishers` VALUES (1,'HarperCollins'),(2,'HarperCollins UK'),(3,'Penguin'),(4,'Viking'),(5,'Vintage Crime/Black Lizard'),(6,'Ballantine Books'),(7,'Tor Books'),(8,'New English Library'),(9,'Abacus'),(10,'Doubleday Books'),(11,'Vintage'),(12,'Doubleday Canada'),(13,'Dell'),(14,'Spectra'),(15,'Hachette UK'),(16,'Random House'),(17,'Simon & Schuster'),(18,'Little, Brown'),(19,'Rosetta Books'),(20,'Doubleday UK'),(21,'Celadon Books'),(22,'A&C Black'),(23,'Macmillan'),(24,'Pan Macmillan'),(25,'Grand Central Publishing'),(26,'Bloomsbury Publishing'),(27,'Del Rey'),(28,'GuildAmerica Books'),(29,'Riverhead Books (Hardcover)'),(30,'WWW.Snowballpublishing.com'),(31,'Allen & Unwin'),(32,'Hutchinson'),(33,'Avery'),(34,'Wordsworth Editions'),(35,'Collector\'s Library');
/*!40000 ALTER TABLE `publishers` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary view structure for view `v_book_sales`
--

DROP TABLE IF EXISTS `v_book_sales`;
/*!50001 DROP VIEW IF EXISTS `v_book_sales`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_book_sales` AS SELECT 
 1 AS `isbn`,
 1 AS `book_name`,
 1 AS `authors`,
 1 AS `publisher_name`,
 1 AS `genres`,
 1 AS `buy_price`,
 1 AS `stock`,
 1 AS `average_rating`,
 1 AS `review_count`,
 1 AS `copies_sold`,
 1 AS `revenue`*/;
SET character_set_client = @saved_cs_client;

--
-- Dumping events for database 'fullpriceb_b2fa154212_database'
--

--
-- Dumping routines for database 'fullpriceb_b2fa154212_database'
--
/*!50003 DROP FUNCTION IF EXISTS `fn_order_total` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO' */ ;
DELIMITER ;;
CREATE  FUNCTION `fn_order_total`(p_order_id INT) RETURNS decimal(10,2)
    READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10, 2);

    SELECT COALESCE(SUM(od.quantity * i.buy_price), 0)
    INTO v_total
    FROM order_details od
    JOIN inventory i ON i.isbn = od.isbn
    WHERE od.order_id = p_order_id;

    RETURN v_total;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_add_order` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO' */ ;
DELIMITER ;;
CREATE  PROCEDURE `sp_add_order`(
    IN  p_customer_id INT,
    IN  p_items       VARCHAR(1000),
    OUT p_order_id    INT
)
BEGIN
    DECLARE v_rest    VARCHAR(1000);   -- part of the list not yet processed
    DECLARE v_item    VARCHAR(100);    -- one "ISBN:quantity" pair
    DECLARE v_isbn    VARCHAR(13);
    DECLARE v_qty_txt VARCHAR(20);

    -- If anything below fails, undo every change and pass the error on
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_order_id = NULL;
        RESIGNAL;
    END;

    -- ---- validate the order as a whole ----
    IF (SELECT COUNT(*) FROM customers WHERE customer_id = p_customer_id) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'An order needs an existing customer.';
    END IF;
    IF p_items IS NULL OR TRIM(p_items) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'An order needs at least one book.';
    END IF;

    START TRANSACTION;

    -- the order itself
    INSERT INTO orders (customer_id, purchase_date)
    VALUES (p_customer_id, CURDATE());
    SET p_order_id = LAST_INSERT_ID();

    -- ---- loop: one line item per "ISBN:quantity" pair ----
    SET v_rest = TRIM(p_items);
    WHILE v_rest <> '' DO
        -- take the first pair off the front of the list
        SET v_item = TRIM(SUBSTRING_INDEX(v_rest, ',', 1));
        SET v_rest = IF(LOCATE(',', v_rest) > 0,
                        TRIM(SUBSTRING(v_rest, LOCATE(',', v_rest) + 1)), '');

        -- split it into ISBN and quantity (no ":quantity" means 1)
        SET v_isbn    = TRIM(SUBSTRING_INDEX(v_item, ':', 1));
        SET v_qty_txt = IF(LOCATE(':', v_item) > 0,
                           TRIM(SUBSTRING_INDEX(v_item, ':', -1)), '1');

        IF (SELECT COUNT(*) FROM inventory WHERE isbn = v_isbn) = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Every book in an order must be in inventory.';
        END IF;
        IF v_qty_txt NOT REGEXP '^[0-9]+$' OR CAST(v_qty_txt AS UNSIGNED) < 1 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Each quantity must be a whole number of at least 1.';
        END IF;
        IF (SELECT COUNT(*) FROM order_details
            WHERE order_id = p_order_id AND isbn = v_isbn) > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'A book can only be listed once per order.';
        END IF;

        -- the INSERT trigger updates stock or rejects the sale
        INSERT INTO order_details (order_id, isbn, quantity)
        VALUES (p_order_id, v_isbn, CAST(v_qty_txt AS UNSIGNED));
    END WHILE;

    COMMIT;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 DROP PROCEDURE IF EXISTS `sp_revenue_report` */;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO' */ ;
DELIMITER ;;
CREATE  PROCEDURE `sp_revenue_report`(
    IN  p_start_date    DATE,
    IN  p_end_date      DATE,
    OUT p_total_revenue DECIMAL(10, 2)
)
BEGIN
    IF p_start_date > p_end_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Start date must be on or before end date.';
    END IF;

    -- Per-order breakdown
    SELECT o.order_id,
           o.purchase_date,
           CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
           SUM(od.quantity)                     AS books_sold,
           fn_order_total(o.order_id)             AS order_total
    FROM orders o
    JOIN customers     c  ON c.customer_id = o.customer_id
    JOIN order_details od ON od.order_id   = o.order_id
    WHERE o.purchase_date BETWEEN p_start_date AND p_end_date
    GROUP BY o.order_id, o.purchase_date, c.first_name, c.last_name
    ORDER BY o.purchase_date DESC, o.order_id DESC;

    -- Grand total for the range, returned through the OUT parameter
    SELECT COALESCE(SUM(od.quantity * i.buy_price), 0)
    INTO p_total_revenue
    FROM orders o
    JOIN order_details od ON od.order_id = o.order_id
    JOIN inventory     i  ON i.isbn     = od.isbn
    WHERE o.purchase_date BETWEEN p_start_date AND p_end_date;
END ;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Final view structure for view `v_book_sales`
--

/*!50001 DROP VIEW IF EXISTS `v_book_sales`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013  SQL SECURITY DEFINER */
/*!50001 VIEW `v_book_sales` AS select `i`.`isbn` AS `isbn`,`i`.`book_name` AS `book_name`,(select group_concat(concat(`a`.`first_name`,' ',`a`.`last_name`) order by `a`.`last_name` ASC separator ', ') from (`book_authors` `ba` join `authors` `a` on((`a`.`author_id` = `ba`.`author_id`))) where (`ba`.`isbn` = `i`.`isbn`)) AS `authors`,`p`.`publisher_name` AS `publisher_name`,(select group_concat(`g`.`genre_name` order by `g`.`genre_name` ASC separator ', ') from (`book_genres` `bg` join `genres` `g` on((`g`.`genre_id` = `bg`.`genre_id`))) where (`bg`.`isbn` = `i`.`isbn`)) AS `genres`,`i`.`buy_price` AS `buy_price`,`i`.`stock` AS `stock`,`i`.`average_rating` AS `average_rating`,`i`.`review_count` AS `review_count`,coalesce(sum(`od`.`quantity`),0) AS `copies_sold`,(coalesce(sum(`od`.`quantity`),0) * `i`.`buy_price`) AS `revenue` from ((`inventory` `i` join `publishers` `p` on((`p`.`publisher_id` = `i`.`publisher_id`))) left join `order_details` `od` on((`od`.`isbn` = `i`.`isbn`))) group by `i`.`isbn`,`i`.`book_name`,`p`.`publisher_name`,`i`.`buy_price`,`i`.`stock`,`i`.`average_rating`,`i`.`review_count` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-25 21:48:18
