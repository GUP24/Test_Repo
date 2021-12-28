CREATE PROCEDURE [stage].[sp_x12_Shell_To_271] 	
	@intJobID int,
	@senderID varchar(100) = 'SENDER         ',
	@receiverID varchar(100) = 'RECEIVER       '
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

DECLARE @isaControlNum varchar(25)
DECLARE @gsControlNum varchar(25)

--SET @senderID = '01-0278678'
--SET @senderID =		'SENDER         '
--SET @receiverID =	'RECEIVER       '
SET @isaControlNum = '100000001'
SET @gsControlNum = '1001'

CREATE TABLE #Output (id int identity(1,1),	data varchar(1000))

CREATE TABLE #tmpHL2000A (id int identity(1,1), data varchar(1000))
CREATE TABLE #tmpHL2000B (id int identity(1,1),	data varchar(1000))
CREATE TABLE #tmpHL2000C (id int identity(1,1),	data varchar(1000))
CREATE TABLE #tmpEB2110C (id int identity(1,1),	data varchar(1000))
CREATE TABLE #tmpNM12120C (id int identity(1,1),	data varchar(1000))
CREATE TABLE #tmpHL2000D (id int identity(1,1),	data varchar(1000))
CREATE TABLE #tmpEB2110D (id int identity(1,1),	data varchar(1000))
CREATE TABLE #tmpNM12120D (id int identity(1,1),	data varchar(1000))

--ISA Segment
INSERT INTO #Output
SELECT	 'ISA*00*          *00*          *ZZ*' + @senderID + '*ZZ*' + @receiverID + '*' 
		+ RIGHT(CONVERT(varchar, GetDate(), 112), 6) + '*'
		+ REPLACE(LEFT(CONVERT(varchar, GetDate(), 108), 5),':','') + '*' 
		+ '^*00501*100000001*0*P*:~'

--GS Segment
INSERT INTO #Output
SELECT	'GS*HB*' + RTRIM(@senderID) + '*' + RTRIM(@receiverID) + '*' 
		+ CONVERT(varchar, GetDate(), 112) + '*'
		+ REPLACE(LEFT(CONVERT(varchar, GetDate(), 108), 5),':','') + '*'
		+ '1001*X*005010X279~'

--ST Segment
INSERT INTO #Output
SELECT DISTINCT 
	'ST*' + 
	ISNULL(Field1,'') + '*' + 
	ISNULL(Field2,'') + '*' + 
	ISNULL(Field3,'') + '~'
FROM DataIOGeneric_300
WHERE mapJobId = @intJobID	

--BHT Segment
INSERT INTO #Output
SELECT DISTINCT 
	'BHT*' + 
	ISNULL(Field4,'') + '*' + 
	ISNULL(Field5,'') + '**' + 
	ISNULL(Field6,'') + '*' + 
	ISNULL(Field7,'') + '~'
FROM DataIOGeneric_300
WHERE mapJobId = @intJobID

--HL 2000A Segment(s)
INSERT INTO #tmpHL2000A
SELECT DISTINCT 
	'HL*' + 
	ISNULL(Field8,'') + '**' +
	ISNULL(Field9,'') + '*' + 
	ISNULL(Field10,'')+ '~'
FROM DataIOGeneric_300
WHERE mapJobId = @intJobID

--Construct EB13 Composite Values (2110C)
UPDATE D
SET Field103 = ISNULL(Field104, '') + ':' +
			ISNULL(Field105, '') + ':' +
			ISNULL(Field106, '') + ':' +
			ISNULL(Field107, '') + ':' +
			ISNULL(Field108, '') + ':' +
			ISNULL(Field109, '') + '::' +
			ISNULL(Field110, '')
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID		

WHILE((SELECT COUNT(*) FROM DataIOGeneric_300 WHERE mapJobID = @intJobID AND Field103 LIKE '%::') > 0)
BEGIN
	UPDATE D
	SET Field103 = LEFT(Field103, LEN(Field103) - 1)
	FROM DataIOGeneric_300 D
	WHERE mapJobID = @intJobID
		AND Field103 LIKE '%::'
		AND Field103 IS NOT NULL
END

UPDATE D
SET Field103 = LEFT(Field103, LEN(Field103) - 1)
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID
	AND SUBSTRING(Field103, LEN(Field103), 1) = ':'
	AND Field103 IS NOT NULL

UPDATE D
SET Field103 = NULL
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID
	AND RTRIM(Field103) = ''

--Copy EB14 Composite Value (2110C)
UPDATE D
SET Field111 = Field112
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID

--Construct EB13 Composite Values (2110D)
UPDATE D
SET Field198 = ISNULL(Field199, '') + ':' +
			ISNULL(Field200, '') + ':' +
			ISNULL(Field201, '') + ':' +
			ISNULL(Field202, '') + ':' +
			ISNULL(Field203, '') + ':' +
			ISNULL(Field204, '') + '::' +
			ISNULL(Field205, '')
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID		

WHILE((SELECT COUNT(*) FROM DataIOGeneric_300 WHERE mapJobID = @intJobID AND Field198 LIKE '%::') > 0)
BEGIN
	UPDATE D
	SET Field198 = LEFT(Field198, LEN(Field198) - 1)
	FROM DataIOGeneric_300 D
	WHERE mapJobID = @intJobID
		AND Field198 LIKE '%::'
		AND Field198 IS NOT NULL
END

UPDATE D
SET Field198 = LEFT(Field198, LEN(Field198) - 1)
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID
	AND SUBSTRING(Field198, LEN(Field198), 1) = ':'
	AND Field198 IS NOT NULL

UPDATE D
SET Field198 = NULL
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID
	AND RTRIM(Field198) = ''

--Construct EB14 Composite Values (2110D)
UPDATE D
SET Field206 = ISNULL(Field207, '') + ':' +
			ISNULL(Field208, '') + ':' +
			ISNULL(Field209, '') + ':' +
			ISNULL(Field210, '') 
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID		

WHILE((SELECT COUNT(*) FROM DataIOGeneric_300 WHERE mapJobID = @intJobID AND Field206 LIKE '%::') > 0)
BEGIN
	UPDATE D
	SET Field206 = LEFT(Field206, LEN(Field206) - 1)
	FROM DataIOGeneric_300 D
	WHERE mapJobID = @intJobID
		AND Field206 LIKE '%::'
		AND Field206 IS NOT NULL
END

UPDATE D
SET Field206 = LEFT(Field206, LEN(Field206) - 1)
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID
	AND SUBSTRING(Field206, LEN(Field206), 1) = ':'
	AND Field206 IS NOT NULL

UPDATE D
SET Field206 = NULL
FROM DataIOGeneric_300 D
WHERE mapJobID = @intJobID
	AND RTRIM(Field206) = ''

WHILE(SELECT COUNT(*) FROM #tmpHL2000A) > 0
BEGIN
	/******************************************************************
	  2000A Loop
	*******************************************************************/
	DECLARE @hl2000A varchar(1000)	
	SET @hl2000A = (SELECT TOP 1 data FROM #tmpHL2000A ORDER BY 1)	
	
	INSERT INTO #Output
	SELECT @hl2000A
	FROM #tmpHL2000A
	
	--AAA 2000A Segments
	INSERT INTO #Output
	SELECT DISTINCT 
		'AAA*' + 
		ISNULL(Field11,'') + '**' + 
		ISNULL(Field12,'') + '*' + 
		ISNULL(Field13,'') + '~'		
	FROM DataIOGeneric_300
	WHERE mapJobId = @intJobID
		AND ('HL*' + 
			ISNULL(Field8,'') + '**' +
			ISNULL(Field9,'') + '*' + 
			ISNULL(Field10,'')+ '~') = @hl2000A
		AND NOT (Field11 IS NULL AND Field12 IS NULL AND Field13 IS NULL)
	
	--NM1 2100A Segment
	INSERT INTO #Output
	SELECT DISTINCT 
		'NM1*' + 
		ISNULL(Field14,'') + '*' + 
		ISNULL(Field15,'') + '*' + 
		ISNULL(Field16,'') + '*****' +
		ISNULL(Field17,'') + '*' +
		ISNULL(Field18,'') + '~'		
	FROM DataIOGeneric_300
	WHERE mapJobId = @intJobID
		AND ('HL*' + 
			ISNULL(Field8,'') + '**' +
			ISNULL(Field9,'') + '*' + 
			ISNULL(Field10,'')+ '~') = @hl2000A

	--PER 2100A Segment
	INSERT INTO #Output
	SELECT DISTINCT 
		'PER*' + 
		ISNULL(Field19,'') + '*' + 
		ISNULL(Field20,'') + '*' + 
		ISNULL(Field21,'') + '*' +
		ISNULL(Field22,'') + '~'			
	FROM DataIOGeneric_300
	WHERE mapJobId = @intJobID
		AND ('HL*' + 
			ISNULL(Field8,'') + '**' +
			ISNULL(Field9,'') + '*' + 
			ISNULL(Field10,'')+ '~') = @hl2000A
		AND NOT (Field19 IS NULL AND Field20 IS NULL AND Field21 IS NULL AND Field22 IS NULL)
	
	--AAA 2100A Segments
	INSERT INTO #Output
	SELECT DISTINCT 
		'AAA*' + 
		ISNULL(Field23,'') + '**' + 
		ISNULL(Field24,'') + '*' + 
		ISNULL(Field25,'') + '~'		
	FROM DataIOGeneric_300
	WHERE mapJobId = @intJobID
		AND ('HL*' + 
			ISNULL(Field8,'') + '**' +
			ISNULL(Field9,'') + '*' + 
			ISNULL(Field10,'')+ '~') = @hl2000A
		AND NOT (Field23 IS NULL AND Field24 IS NULL AND Field25 IS NULL)
	
	/******************************************************************
	  2000B Loop
	*******************************************************************/
	
	--HL 2000A Segment(s)
	INSERT INTO #tmpHL2000B
	SELECT DISTINCT 
		'HL*' + 
		ISNULL(Field26,'') + '*' +
		ISNULL(Field27,'') + '*' + 
		ISNULL(Field28,'') + '*' +
		ISNULL(Field29,'') + '~'
	FROM DataIOGeneric_300
	WHERE mapJobId = @intJobID
		AND NOT (Field26 IS NULL AND Field27 IS NULL AND Field28 IS NULL AND Field29 IS NULL)
		AND ('HL*' + 
			ISNULL(Field8,'') + '**' +
			ISNULL(Field9,'') + '*' + 
			ISNULL(Field10,'')+ '~') = @hl2000A

	WHILE(SELECT COUNT(*) FROM #tmpHL2000B) > 0
	BEGIN
		DECLARE @hl2000B varchar(1000)	
		SET @hl2000B = (SELECT TOP 1 data FROM #tmpHL2000B ORDER BY 1)		
		INSERT INTO #Output SELECT @hl2000B	FROM #tmpHL2000B
		
		--NM1 2100B Segment
		INSERT INTO #Output
		SELECT DISTINCT 
			'NM1*' + 
			ISNULL(Field30,'') + '*' + 
			ISNULL(Field31,'') + '*' + 
			ISNULL(Field32,'') + '*' +
			ISNULL(Field33,'') + '*' +
			ISNULL(Field34,'') + '**' +
			ISNULL(Field35,'') + '*' +
			ISNULL(Field36,'') + '*' +
			ISNULL(Field37,'') + '~'
		FROM DataIOGeneric_300
		WHERE mapJobId = @intJobID
			AND 'HL*' + 
				ISNULL(Field26,'') + '*' +
				ISNULL(Field27,'') + '*' + 
				ISNULL(Field28,'') + '*' +
				ISNULL(Field29,'') + '~' = @hl2000B
		
		--REF 2100B Segment
		INSERT INTO #Output
		SELECT DISTINCT 
			'REF*' + 
			ISNULL(Field38,'') + '*' + 
			ISNULL(Field39,'') + '*' + 
			ISNULL(Field40,'') + '~'
		FROM DataIOGeneric_300
		WHERE mapJobId = @intJobID
			AND 'HL*' + 
				ISNULL(Field26,'') + '*' +
				ISNULL(Field27,'') + '*' + 
				ISNULL(Field28,'') + '*' +
				ISNULL(Field29,'') + '~' = @hl2000B
			AND NOT (Field38 IS NULL AND Field39 IS NULL AND Field40 IS NULL)
		
		--AAA 2100B Segments
		INSERT INTO #Output
		SELECT DISTINCT 
			'AAA*' + 
			ISNULL(Field41,'') + '**' + 
			ISNULL(Field42,'') + '*' + 
			ISNULL(Field43,'') + '~'		
		FROM DataIOGeneric_300
		WHERE mapJobId = @intJobID
			AND 'HL*' + 
				ISNULL(Field26,'') + '*' +
				ISNULL(Field27,'') + '*' + 
				ISNULL(Field28,'') + '*' +
				ISNULL(Field29,'') + '~' = @hl2000B
			AND NOT (Field41 IS NULL AND Field42 IS NULL AND Field43 IS NULL)
		
		--PRV 2100B Segments
		INSERT INTO #Output
		SELECT DISTINCT 
			'PRV*' + 
			ISNULL(Field44,'') + '**' + 
			ISNULL(Field45,'') + '*' + 
			ISNULL(Field46,'') + '~'		
		FROM DataIOGeneric_300
		WHERE mapJobId = @intJobID
			AND 'HL*' + 
				ISNULL(Field26,'') + '*' +
				ISNULL(Field27,'') + '*' + 
				ISNULL(Field28,'') + '*' +
				ISNULL(Field29,'') + '~' = @hl2000B
			AND NOT (Field44 IS NULL AND Field45 IS NULL AND Field46 IS NULL)
			
		/******************************************************************
		  2000C Loop
		*******************************************************************/
		--HL 2000C Segment(s)
		INSERT INTO #tmpHL2000C
		SELECT DISTINCT 
			'HL*' + 
			ISNULL(Field47,'') + '*' +
			ISNULL(Field48,'') + '*' + 
			ISNULL(Field49,'') + '*' +
			ISNULL(Field50,'') + '~'
		FROM DataIOGeneric_300
		WHERE mapJobId = @intJobID
			AND NOT (Field47 IS NULL AND Field48 IS NULL AND Field49 IS NULL AND Field50 IS NULL)
			AND 'HL*' + 
				ISNULL(Field26,'') + '*' +
				ISNULL(Field27,'') + '*' + 
				ISNULL(Field28,'') + '*' +
				ISNULL(Field29,'') + '~' = @hl2000B

		WHILE(SELECT COUNT(*) FROM #tmpHL2000C) > 0
		BEGIN
			DECLARE @hl2000C varchar(1000)	
			SET @hl2000C = (SELECT TOP 1 data FROM #tmpHL2000C ORDER BY 1)
			INSERT INTO #Output SELECT @hl2000C	FROM #tmpHL2000C
			
			--TRN 2100C Segments
			INSERT INTO #Output
			SELECT DISTINCT 
				'TRN*' + 
				ISNULL(Field51,'') + '*' + 
				ISNULL(Field52,'') + '*' + 
				ISNULL(Field53,'') + '*' +
				ISNULL(Field54,'') + '~'		
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field51 IS NULL AND Field52 IS NULL AND Field53 IS NULL AND Field54 IS NULL)
			
			--NM1 2100C Segments
			INSERT INTO #Output
			SELECT DISTINCT 
				'NM1*' + 
				ISNULL(Field55,'') + '*' + 
				ISNULL(Field56,'') + '*' + 
				ISNULL(Field57,'') + '*' +
				ISNULL(Field58,'') + '*' +
				ISNULL(Field59,'') + '**' +
				ISNULL(Field60,'') + '*' +
				ISNULL(Field61,'') + '*' +				
				ISNULL(Field62,'') + '~'		
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
			
			--REF 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'REF*' + 
				ISNULL(Field63,'') + '*' + 
				ISNULL(Field64,'') + '*' + 
				ISNULL(Field65,'') + '~'
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field63 IS NULL AND Field64 IS NULL AND Field65 IS NULL)
			
			--N3 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'N3*' + 
				ISNULL(Field66,'') + '*' + 
				ISNULL(Field67,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field66 IS NULL AND Field67 IS NULL)
			
			--N4 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'N4*' + 
				ISNULL(Field68,'') + '*' + 
				ISNULL(Field69,'') + '*' + 
				ISNULL(Field70,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field68 IS NULL AND Field69 IS NULL AND Field70 IS NULL)
			
			--AAA 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'AAA*' + 
				ISNULL(Field71,'') + '**' + 
				ISNULL(Field72,'') + '*' + 
				ISNULL(Field73,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field71 IS NULL AND Field72 IS NULL AND Field73 IS NULL)
			
			--PRV 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'PRV*' + 
				ISNULL(Field74,'') + '*' + 
				ISNULL(Field75,'') + '*' + 
				ISNULL(Field76,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field74 IS NULL AND Field75 IS NULL AND Field76 IS NULL)
			
			--DMG 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'DMG*' + 
				ISNULL(Field77,'') + '*' + 
				ISNULL(Field78,'') + '*' + 
				ISNULL(Field79,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field77 IS NULL AND Field78 IS NULL AND Field79 IS NULL)
			
			--INS 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'INS*' + 
				ISNULL(Field80,'') + '*' + 
				ISNULL(Field81,'') + '*' + 
				ISNULL(Field82,'') + '*' + 
				ISNULL(Field83,'') + '*************' +
				ISNULL(Field84,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field80 IS NULL AND Field81 IS NULL AND Field82 IS NULL AND Field83 IS NULL AND Field84 IS NULL)
			
			--HI 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'HI*' + 
				ISNULL(Field86,'') + ':' + 
				ISNULL(Field87,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field86 IS NULL AND Field87 IS NULL)
			
			--DTP 2100C Segment
			INSERT INTO #Output
			SELECT DISTINCT 
				'DTP*' + 
				ISNULL(Field88,'') + '*' + 
				ISNULL(Field89,'') + '*' + 
				ISNULL(Field90,'') + '~'								
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field88 IS NULL AND Field89 IS NULL AND Field90 IS NULL)
			
			/******************************************************************
			  2110C Loop
			*******************************************************************/
			--EB 2110C Segment(s)
			INSERT INTO #tmpEB2110C
			SELECT DISTINCT 
				'EB*' + 
				ISNULL(Field91,'') + '*' +
				ISNULL(Field92,'') + '*' + 
				ISNULL(Field93,'') + '*' +
				ISNULL(Field94,'') + '*' +
				ISNULL(Field95,'') + '*' +
				ISNULL(Field96,'') + '*' +
				ISNULL(Field97,'') + '*' +
				ISNULL(Field98,'') + '*' +
				ISNULL(Field99,'') + '*' +
				ISNULL(Field100,'') + '*' +
				ISNULL(Field101,'') + '*' +
				ISNULL(Field102,'') + '*' +
				ISNULL(Field103,'') + '*' +
				ISNULL(Field111,'') + '~'				
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID				
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C				
				AND NOT (Field91 IS NULL AND Field92 IS NULL AND Field93 IS NULL AND Field94 IS NULL
					 AND Field95 IS NULL AND Field96 IS NULL AND Field97 IS NULL AND Field98 IS NULL
					 AND Field99 IS NULL AND Field100 IS NULL AND Field101 IS NULL AND Field102 IS NULL
					 AND Field103 IS NULL AND Field111 IS NULL)

			WHILE(SELECT COUNT(*) FROM #tmpEB2110C) > 0
			BEGIN
				DECLARE @eb2110C varchar(1000)	
				SET @eb2110C = (SELECT TOP 1 data FROM #tmpEB2110C ORDER BY 1)
				INSERT INTO #Output SELECT @eb2110C	FROM #tmpEB2110C										
				
				--HSD 2110C Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'HSD*' + 
					ISNULL(Field113,'') + '*' + 
					ISNULL(Field114,'') + '*' + 
					ISNULL(Field115,'') + '*' + 
					ISNULL(Field116,'') + '*' + 
					ISNULL(Field117,'') + '*' + 
					ISNULL(Field118,'') + '*' + 
					ISNULL(Field119,'') + '*' + 
					ISNULL(Field120,'') + '~'
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'EB*' + 
						ISNULL(Field91,'') + '*' +
						ISNULL(Field92,'') + '*' + 
						ISNULL(Field93,'') + '*' +
						ISNULL(Field94,'') + '*' +
						ISNULL(Field95,'') + '*' +
						ISNULL(Field96,'') + '*' +
						ISNULL(Field97,'') + '*' +
						ISNULL(Field98,'') + '*' +
						ISNULL(Field99,'') + '*' +
						ISNULL(Field100,'') + '*' +
						ISNULL(Field101,'') + '*' +
						ISNULL(Field102,'') + '*' +
						ISNULL(Field103,'') + '*' +
						ISNULL(Field111,'') + '~' = @eb2110C
					AND NOT (Field113 IS NULL AND Field114 IS NULL AND Field115 IS NULL AND Field116 IS NULL
						 AND Field117 IS NULL AND Field118 IS NULL AND Field119 IS NULL AND Field120 IS NULL)						 
						 
				--DTP 2110C Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'AAA*' + 
					ISNULL(Field121,'') + '**' + 
					ISNULL(Field122,'') + '*' + 
					ISNULL(Field123,'') + '~'
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'EB*' + 
						ISNULL(Field91,'') + '*' +
						ISNULL(Field92,'') + '*' + 
						ISNULL(Field93,'') + '*' +
						ISNULL(Field94,'') + '*' +
						ISNULL(Field95,'') + '*' +
						ISNULL(Field96,'') + '*' +
						ISNULL(Field97,'') + '*' +
						ISNULL(Field98,'') + '*' +
						ISNULL(Field99,'') + '*' +
						ISNULL(Field100,'') + '*' +
						ISNULL(Field101,'') + '*' +
						ISNULL(Field102,'') + '*' +
						ISNULL(Field103,'') + '*' +
						ISNULL(Field111,'') + '~' = @eb2110C
					AND NOT (Field121 IS NULL AND Field122 IS NULL AND Field123 IS NULL)	
					
				--AAA 2110C Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'DTP*' + 
					ISNULL(Field124,'') + '*' + 
					ISNULL(Field125,'') + '*' + 
					ISNULL(Field126,'') + '~'
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'EB*' + 
						ISNULL(Field91,'') + '*' +
						ISNULL(Field92,'') + '*' + 
						ISNULL(Field93,'') + '*' +
						ISNULL(Field94,'') + '*' +
						ISNULL(Field95,'') + '*' +
						ISNULL(Field96,'') + '*' +
						ISNULL(Field97,'') + '*' +
						ISNULL(Field98,'') + '*' +
						ISNULL(Field99,'') + '*' +
						ISNULL(Field100,'') + '*' +
						ISNULL(Field101,'') + '*' +
						ISNULL(Field102,'') + '*' +
						ISNULL(Field103,'') + '*' +
						ISNULL(Field111,'') + '~' = @eb2110C
					AND NOT (Field124 IS NULL AND Field125 IS NULL AND Field126 IS NULL)	
				
				/******************************************************************
				  2120C Loop
				*******************************************************************/
				--NM1 2120C	Segment(s)
				INSERT INTO #tmpNM12120C
				SELECT DISTINCT
					'NM1*' +
					ISNULL(Field128,'') + '*' +
					ISNULL(Field129,'') + '*' +
					ISNULL(Field130,'') + '*' +
					ISNULL(Field131,'') + '*' +
					ISNULL(Field132,'') + '**' +
					ISNULL(Field133,'') + '*' +
					ISNULL(Field134,'') + '*' +
					ISNULL(Field135,'') + '*' +
					ISNULL(Field136,'') + '~'
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID 					
					AND 'EB*' + 
						ISNULL(Field91,'') + '*' +
						ISNULL(Field92,'') + '*' + 
						ISNULL(Field93,'') + '*' +
						ISNULL(Field94,'') + '*' +
						ISNULL(Field95,'') + '*' +
						ISNULL(Field96,'') + '*' +
						ISNULL(Field97,'') + '*' +
						ISNULL(Field98,'') + '*' +
						ISNULL(Field99,'') + '*' +
						ISNULL(Field100,'') + '*' +
						ISNULL(Field101,'') + '*' +
						ISNULL(Field102,'') + '*' +
						ISNULL(Field103,'') + '*' +
						ISNULL(Field111,'') + '~' = @eb2110C
					AND NOT (Field128 IS NULL AND Field129 IS NULL AND Field130 IS NULL AND Field131 IS NULL
						 AND Field132 IS NULL AND Field133 IS NULL AND Field134 IS NULL AND Field135 IS NULL
						 AND Field136 IS NULL)
				
				WHILE(SELECT COUNT(*) FROM #tmpNM12120C) > 0
				BEGIN
					DECLARE @nm12120C varchar(1000)	
					SET @nm12120C = (SELECT TOP 1 data FROM #tmpNM12120C ORDER BY 1)
					
					--LS Segment
					INSERT INTO #Output
					SELECT 'LS*2120~'					
					
					--NM1 Segment
					INSERT INTO #Output SELECT @nm12120C FROM #tmpNM12120C
					
					--N3 Segment
					INSERT INTO #Output
					SELECT DISTINCT
						'N3*' +
						ISNULL(Field137,'') + '*' +
						ISNULL(Field138,'') + '~'
					FROM DataIOGeneric_300
					WHERE mapJobID = @intJobID
						AND 'NM1*' +
							ISNULL(Field128,'') + '*' +
							ISNULL(Field129,'') + '*' +
							ISNULL(Field130,'') + '*' +
							ISNULL(Field131,'') + '*' +
							ISNULL(Field132,'') + '**' +
							ISNULL(Field133,'') + '*' +
							ISNULL(Field134,'') + '*' +
							ISNULL(Field135,'') + '*' +
							ISNULL(Field136,'') + '~' = @nm12120C
						AND NOT (Field137 IS NULL AND Field138 IS NULL)
					
					--N4 Segment
					INSERT INTO #Output
					SELECT DISTINCT
						'N4*' +
						ISNULL(Field139,'') + '*' +
						ISNULL(Field140,'') + '*' +
						ISNULL(Field141,'') + '*' +
						ISNULL(Field142,'') + '~'
					FROM DataIOGeneric_300
					WHERE mapJobID = @intJobID
						AND 'NM1*' +
							ISNULL(Field128,'') + '*' +
							ISNULL(Field129,'') + '*' +
							ISNULL(Field130,'') + '*' +
							ISNULL(Field131,'') + '*' +
							ISNULL(Field132,'') + '**' +
							ISNULL(Field133,'') + '*' +
							ISNULL(Field134,'') + '*' +
							ISNULL(Field135,'') + '*' +
							ISNULL(Field136,'') + '~' = @nm12120C
						AND NOT (Field139 IS NULL AND Field140 IS NULL AND Field141 IS NULL AND Field142 IS NULL)					
					
					--LE Segment
					INSERT INTO #Output
					SELECT 'LE*2120~'
					
					DELETE FROM #tmpNM12120C WHERE id = (SELECT MIN(id) FROM #tmpNM12120C)
				END
				DELETE FROM #tmpEB2110C WHERE id = (SELECT MIN(id) FROM #tmpEB2110C)
			END
			
			/******************************************************************
			  2000D Loop
			*******************************************************************/
			--HL 2000D Segment(s)
			INSERT INTO #tmpHL2000D
			SELECT DISTINCT 
				'HL*' + 
				ISNULL(Field144,'') + '*' +
				ISNULL(Field145,'') + '*' + 
				ISNULL(Field146,'') + '*' +
				ISNULL(Field147,'') + '~'
			FROM DataIOGeneric_300
			WHERE mapJobId = @intJobID				
				AND 'HL*' + 
					ISNULL(Field47,'') + '*' +
					ISNULL(Field48,'') + '*' + 
					ISNULL(Field49,'') + '*' +
					ISNULL(Field50,'') + '~' = @hl2000C
				AND NOT (Field144 IS NULL AND Field145 IS NULL AND Field146 IS NULL AND Field147 IS NULL)
			
			WHILE(SELECT COUNT(*) FROM #tmpHL2000D) > 0
			BEGIN
				DECLARE @hl2000D varchar(1000)	
				SET @hl2000D = (SELECT TOP 1 data FROM #tmpHL2000D ORDER BY 1)
				INSERT INTO #Output SELECT @hl2000D	FROM #tmpHL2000D
				
				--TRN 2100D Segments
				INSERT INTO #Output
				SELECT DISTINCT 
					'TRN*' + 
					ISNULL(Field148,'') + '*' + 
					ISNULL(Field149,'') + '*' + 
					ISNULL(Field150,'') + '*' +
					ISNULL(Field151,'') + '~'		
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field148 IS NULL AND Field149 IS NULL AND Field150 IS NULL AND Field151 IS NULL)
				
				--NM1 2100D Segments
				INSERT INTO #Output
				SELECT DISTINCT 
					'NM1*' + 
					ISNULL(Field152,'') + '*' + 
					ISNULL(Field153,'') + '*' + 
					ISNULL(Field154,'') + '*' +
					ISNULL(Field155,'') + '*' +
					ISNULL(Field156,'') + '**' +
					ISNULL(Field157,'') + '~'		
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
				
				--REF 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'REF*' + 
					ISNULL(Field158,'') + '*' + 
					ISNULL(Field159,'') + '*' + 
					ISNULL(Field160,'') + '~'
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field158 IS NULL AND Field159 IS NULL AND Field160 IS NULL)
				
				--N3 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'N3*' + 
					ISNULL(Field161,'') + '*' + 
					ISNULL(Field162,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field161 IS NULL AND Field162 IS NULL)
				
				--N4 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'N4*' + 
					ISNULL(Field163,'') + '*' + 
					ISNULL(Field164,'') + '*' + 
					ISNULL(Field165,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field163 IS NULL AND Field164 IS NULL AND Field165 IS NULL)
				
				--AAA 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'AAA*' + 
					ISNULL(Field166,'') + '**' + 
					ISNULL(Field167,'') + '*' + 
					ISNULL(Field168,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field166 IS NULL AND Field167 IS NULL AND Field168 IS NULL)
				
				--PRV 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'PRV*' + 
					ISNULL(Field169,'') + '*' + 
					ISNULL(Field170,'') + '*' + 
					ISNULL(Field171,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field169 IS NULL AND Field170 IS NULL AND Field171 IS NULL)
				
				--DMG 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'DMG*' + 
					ISNULL(Field172,'') + '*' + 
					ISNULL(Field173,'') + '*' + 
					ISNULL(Field174,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field172 IS NULL AND Field173 IS NULL AND Field174 IS NULL)
				
				--INS 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'INS*' + 
					ISNULL(Field175,'') + '*' + 
					ISNULL(Field176,'') + '*' + 
					ISNULL(Field177,'') + '*' + 
					ISNULL(Field178,'') + '*************' +
					ISNULL(Field179,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field175 IS NULL AND Field176 IS NULL AND Field177 IS NULL AND Field178 IS NULL AND Field179 IS NULL)
				
				--HI 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'HI*' + 
					ISNULL(Field181,'') + ':' + 
					ISNULL(Field182,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field181 IS NULL AND Field182 IS NULL)
				
				--DTP 2100D Segment
				INSERT INTO #Output
				SELECT DISTINCT 
					'DTP*' + 
					ISNULL(Field183,'') + '*' + 
					ISNULL(Field184,'') + '*' + 
					ISNULL(Field185,'') + '~'								
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D
					AND NOT (Field183 IS NULL AND Field184 IS NULL AND Field185 IS NULL)	
				
				/******************************************************************
					2110D Loop
				*******************************************************************/
				--EB 2110D Segment(s)
				INSERT INTO #tmpEB2110D
				SELECT DISTINCT 
					'EB*' + 
					ISNULL(Field186,'') + '*' +
					ISNULL(Field187,'') + '*' + 
					ISNULL(Field188,'') + '*' +
					ISNULL(Field189,'') + '*' +
					ISNULL(Field190,'') + '*' +
					ISNULL(Field191,'') + '*' +
					ISNULL(Field192,'') + '*' +
					ISNULL(Field193,'') + '*' +
					ISNULL(Field194,'') + '*' +
					ISNULL(Field195,'') + '*' +
					ISNULL(Field196,'') + '*' +
					ISNULL(Field197,'') + '*' +
					ISNULL(Field198,'') + '*' +
					ISNULL(Field206,'') + '~'				
				FROM DataIOGeneric_300
				WHERE mapJobId = @intJobID				
					AND 'HL*' + 
						ISNULL(Field144,'') + '*' +
						ISNULL(Field145,'') + '*' + 
						ISNULL(Field146,'') + '*' +
						ISNULL(Field147,'') + '~' = @hl2000D				
					AND NOT (Field186 IS NULL AND Field187 IS NULL AND Field188 IS NULL AND Field189 IS NULL
						 AND Field190 IS NULL AND Field191 IS NULL AND Field192 IS NULL AND Field193 IS NULL
						 AND Field194 IS NULL AND Field195 IS NULL AND Field196 IS NULL AND Field197 IS NULL
						 AND Field198 IS NULL AND Field206 IS NULL)

				WHILE(SELECT COUNT(*) FROM #tmpEB2110D) > 0
				BEGIN
					DECLARE @eb2110D varchar(1000)	
					SET @eb2110D = (SELECT TOP 1 data FROM #tmpEB2110D ORDER BY 1)
					INSERT INTO #Output SELECT @eb2110D	FROM #tmpEB2110D
					
					--HSD 2110D Segment
					INSERT INTO #Output
					SELECT DISTINCT 
						'HSD*' + 
						ISNULL(Field211,'') + '*' + 
						ISNULL(Field212,'') + '*' + 
						ISNULL(Field213,'') + '*****~'
					FROM DataIOGeneric_300
					WHERE mapJobId = @intJobID
						AND 'EB*' + 
							ISNULL(Field186,'') + '*' +
							ISNULL(Field187,'') + '*' + 
							ISNULL(Field188,'') + '*' +
							ISNULL(Field189,'') + '*' +
							ISNULL(Field190,'') + '*' +
							ISNULL(Field191,'') + '*' +
							ISNULL(Field192,'') + '*' +
							ISNULL(Field193,'') + '*' +
							ISNULL(Field194,'') + '*' +
							ISNULL(Field195,'') + '*' +
							ISNULL(Field196,'') + '*' +
							ISNULL(Field197,'') + '*' +
							ISNULL(Field198,'') + '*' +
							ISNULL(Field206,'') + '~' = @eb2110D
						AND NOT (Field211 IS NULL AND Field212 IS NULL AND Field213 IS NULL)						 
							 
					--DTP 2110D Segment
					INSERT INTO #Output
					SELECT DISTINCT 
						'DTP*' + 
						ISNULL(Field214,'') + '*' + 
						ISNULL(Field215,'') + '*' + 
						ISNULL(Field216,'') + '~'
					FROM DataIOGeneric_300
					WHERE mapJobId = @intJobID
						AND 'EB*' + 
							ISNULL(Field186,'') + '*' +
							ISNULL(Field187,'') + '*' + 
							ISNULL(Field188,'') + '*' +
							ISNULL(Field189,'') + '*' +
							ISNULL(Field190,'') + '*' +
							ISNULL(Field191,'') + '*' +
							ISNULL(Field192,'') + '*' +
							ISNULL(Field193,'') + '*' +
							ISNULL(Field194,'') + '*' +
							ISNULL(Field195,'') + '*' +
							ISNULL(Field196,'') + '*' +
							ISNULL(Field197,'') + '*' +
							ISNULL(Field198,'') + '*' +
							ISNULL(Field206,'') + '~' = @eb2110D
						AND NOT (Field214 IS NULL AND Field215 IS NULL AND Field216 IS NULL)	
						
					--AAA 2110D Segment
					INSERT INTO #Output
					SELECT DISTINCT 
						'AAA*' + 
						ISNULL(Field217,'') + '**' + 
						ISNULL(Field218,'') + '*' + 
						ISNULL(Field219,'') + '~'
					FROM DataIOGeneric_300
					WHERE mapJobId = @intJobID
						AND 'EB*' + 
							ISNULL(Field186,'') + '*' +
							ISNULL(Field187,'') + '*' + 
							ISNULL(Field188,'') + '*' +
							ISNULL(Field189,'') + '*' +
							ISNULL(Field190,'') + '*' +
							ISNULL(Field191,'') + '*' +
							ISNULL(Field192,'') + '*' +
							ISNULL(Field193,'') + '*' +
							ISNULL(Field194,'') + '*' +
							ISNULL(Field195,'') + '*' +
							ISNULL(Field196,'') + '*' +
							ISNULL(Field197,'') + '*' +
							ISNULL(Field198,'') + '*' +
							ISNULL(Field206,'') + '~' = @eb2110D
						AND NOT (Field217 IS NULL AND Field218 IS NULL AND Field219 IS NULL)
					
					--III 2115D Segment
					INSERT INTO #Output
					SELECT DISTINCT 
						'III*' + 
						ISNULL(Field220,'') + '*' + 
						ISNULL(Field221,'') + '*' + 
						ISNULL(Field222,'') + '*~'
					FROM DataIOGeneric_300
					WHERE mapJobId = @intJobID
						AND 'EB*' + 
							ISNULL(Field186,'') + '*' +
							ISNULL(Field187,'') + '*' + 
							ISNULL(Field188,'') + '*' +
							ISNULL(Field189,'') + '*' +
							ISNULL(Field190,'') + '*' +
							ISNULL(Field191,'') + '*' +
							ISNULL(Field192,'') + '*' +
							ISNULL(Field193,'') + '*' +
							ISNULL(Field194,'') + '*' +
							ISNULL(Field195,'') + '*' +
							ISNULL(Field196,'') + '*' +
							ISNULL(Field197,'') + '*' +
							ISNULL(Field198,'') + '*' +
							ISNULL(Field206,'') + '~' = @eb2110D
						AND NOT (Field220 IS NULL AND Field221 IS NULL AND Field222 IS NULL)	
					
					/******************************************************************
					  2120D Loop
					*******************************************************************/
					--NM1 2120D	Segment(s)
					INSERT INTO #tmpNM12120D
					SELECT DISTINCT
						'NM1*' +
						ISNULL(Field224,'') + '*' +
						ISNULL(Field225,'') + '*' +
						ISNULL(Field226,'') + '*' +
						ISNULL(Field227,'') + '*' +
						ISNULL(Field228,'') + '**' +
						ISNULL(Field229,'') + '*' +
						ISNULL(Field230,'') + '*' +
						ISNULL(Field231,'') + '*' +
						ISNULL(Field232,'') + '~'
					FROM DataIOGeneric_300
					WHERE mapJobId = @intJobID 					
						AND 'EB*' + 
							ISNULL(Field186,'') + '*' +
							ISNULL(Field187,'') + '*' + 
							ISNULL(Field188,'') + '*' +
							ISNULL(Field189,'') + '*' +
							ISNULL(Field190,'') + '*' +
							ISNULL(Field191,'') + '*' +
							ISNULL(Field192,'') + '*' +
							ISNULL(Field193,'') + '*' +
							ISNULL(Field194,'') + '*' +
							ISNULL(Field195,'') + '*' +
							ISNULL(Field196,'') + '*' +
							ISNULL(Field197,'') + '*' +
							ISNULL(Field198,'') + '*' +
							ISNULL(Field206,'') + '~' = @eb2110D
						AND NOT (Field224 IS NULL AND Field225 IS NULL AND Field226 IS NULL AND Field227 IS NULL
							 AND Field228 IS NULL AND Field228 IS NULL AND Field229 IS NULL AND Field230 IS NULL
							 AND Field231 IS NULL)
					
					WHILE(SELECT COUNT(*) FROM #tmpNM12120D) > 0
					BEGIN
						DECLARE @nm12120D varchar(1000)	
						SET @nm12120D = (SELECT TOP 1 data FROM #tmpNM12120D ORDER BY 1)
						
						--LS 2120D Segment
						INSERT INTO #Output
						SELECT 'LS*2120~'					
						
						--NM1 Segment
						INSERT INTO #Output SELECT @nm12120D FROM #tmpNM12120D
						
						--N3 2120D Segment
						INSERT INTO #Output
						SELECT DISTINCT
							'N3*' +
							ISNULL(Field233,'') + '*' +
							ISNULL(Field234,'') + '~'
						FROM DataIOGeneric_300
						WHERE mapJobID = @intJobID
							AND 'NM1*' +
								ISNULL(Field224,'') + '*' +
								ISNULL(Field225,'') + '*' +
								ISNULL(Field226,'') + '*' +
								ISNULL(Field227,'') + '*' +
								ISNULL(Field228,'') + '**' +
								ISNULL(Field229,'') + '*' +
								ISNULL(Field230,'') + '*' +
								ISNULL(Field231,'') + '*' +
								ISNULL(Field232,'') + '~' = @nm12120D
							AND NOT (Field233 IS NULL AND Field234 IS NULL)
						
						--N4 2120D Segment
						INSERT INTO #Output
						SELECT DISTINCT
							'N4*' +
							ISNULL(Field235,'') + '*' +
							ISNULL(Field236,'') + '*' +
							ISNULL(Field237,'') + '*' +
							ISNULL(Field238,'') + '*' +
							ISNULL(Field239,'') + '*' +
							ISNULL(Field240,'') + '~'
						FROM DataIOGeneric_300
						WHERE mapJobID = @intJobID
							AND 'NM1*' +
								ISNULL(Field224,'') + '*' +
								ISNULL(Field225,'') + '*' +
								ISNULL(Field226,'') + '*' +
								ISNULL(Field227,'') + '*' +
								ISNULL(Field228,'') + '**' +
								ISNULL(Field229,'') + '*' +
								ISNULL(Field230,'') + '*' +
								ISNULL(Field231,'') + '*' +
								ISNULL(Field232,'') + '~' = @nm12120D
							AND NOT (Field235 IS NULL AND Field236 IS NULL AND Field237 IS NULL AND Field238 IS NULL
								 AND Field239 IS NULL AND Field240 IS NULL)					
						
						--LE 2120D Segment
						INSERT INTO #Output
						SELECT 'LE*2120~'
						
						DELETE FROM #tmpNM12120D WHERE id = (SELECT MIN(id) FROM #tmpNM12120D)
					END
					DELETE FROM #tmpEB2110D WHERE id = (SELECT MIN(id) FROM #tmpEB2110D)
				END
				DELETE FROM #tmpHL2000D WHERE id = (SELECT MIN(id) FROM #tmpHL2000D)
			END
			DELETE FROM #tmpHL2000C WHERE id = (SELECT MIN(id) FROM #tmpHL2000C)
		END		
		DELETE FROM #tmpHL2000B WHERE id = (SELECT MIN(id) FROM #tmpHL2000B)
	END		
	DELETE FROM #tmpHL2000A WHERE id = (SELECT MIN(id) FROM #tmpHL2000A)
END

--SE Segment
INSERT INTO #Output
SELECT 'SE*' + 
		(SELECT CONVERT(varchar, COUNT(*) - 1) FROM #Output) + '*' +
		ISNULL(Field244,'') + '~'
FROM DataIOGeneric_300
WHERE mapJobID = @intJobID

--GE Segment
INSERT INTO #Output
SELECT 'GE*1*' + @gsControlNum + '~'

--IEA Segment
INSERT INTO #Output
SELECT 'IEA*1*' + @isaControlNum + '~'

--Cleanup
IF object_id('tempdb..#tmpHL2000A') IS NOT NULL
BEGIN DROP TABLE #tmpHL2000A END

IF object_id('tempdb..#tmpHL2000B') IS NOT NULL
BEGIN DROP TABLE #tmpHL2000B END

IF object_id('tempdb..#tmpHL2000C') IS NOT NULL
BEGIN DROP TABLE #tmpHL2000C END

IF object_id('tempdb..#tmpEB2110C') IS NOT NULL
BEGIN DROP TABLE #tmpEB2110C END

IF object_id('tempdb..#tmpNM12120C') IS NOT NULL
BEGIN DROP TABLE #tmpNM12120C END

IF object_id('tempdb..#tmpHL2000D') IS NOT NULL
BEGIN DROP TABLE #tmpHL2000D END

IF object_id('tempdb..#tmpEB2110D') IS NOT NULL
BEGIN DROP TABLE #tmpEB2110D END

IF object_id('tempdb..#tmpNM12120D') IS NOT NULL
BEGIN DROP TABLE #tmpNM12120D END

WHILE (SELECT COUNT(*) FROM #Output WHERE data like '%*~') > 0
BEGIN
	UPDATE #Output
	SET data = REPLACE(data, '*~', '~')
	WHERE data like '%*~'
END

SELECT data FROM #Output ORDER BY id

DROP TABLE #Output
    
END

GO

EXEC DBA.StageToDBO   

GO