CREATE PROCEDURE stage.sp_JobLogic_Wescom_C05_Igoe_COBRA
		(
				@intEmployersID  as int,   
				@intJobsID    as int,  
				@intLogLoadID  as int,  
				@intTestMode  as int,  
				@intAuditMode  as int,  
				@intTrackChanges  as int  
		)


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the COBRA data
			feed from Wescom to Igoe

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui			08/30/2004

History:	Thuy Bui			08/30/2004		Created

			Thuy Bui			02/10/2005		Err People that we have already sent

			Thuy Bui			03/14/2006		TD #1160, Wescom-C05-Igoe: Update plan code mapping for Kaiser options		
			
			Richard W Collins	08/04/2006		Converted to DP.NET
			
			Gopala				01/15/2007		Changed PLAN Code mapping per TD #2041
			
			Richard W Collins	03/26/2007		Modified TD #2228 (BAEDI) and ITG #49850
												Updated PLAN code mapping for Medical

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 63
SET		@intJobsID 			= 607
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Wescom_C05_Igoe_COBRA] 		@intEmployersID, 
												@intJobsID,
												@intLogLoadID,
												@intTestMode,
												@intAuditMode,
												@intTrackChanges
												
												
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)

/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 63
	SET		@intJobsID 			= 607
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Wescom_C05_Igoe_COBRA'
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'DataOut Stored Procedure'

EXEC sp_DATAOUT_Wescom_C05_Igoe_COBRA		@intEmployersID, 
											@intJobsID,
											@intLogLoadID

						

						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID



								
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Additonal CONVERSION
*************************************************************************/
create table #tmp
      (
      	PersonsMapperID	uniqueidentifier
      )
      
      
-- Medical
INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_1]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_1]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


-- Dental
DELETE	
FROM	#tmp


INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_2]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_2]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


-- Vision
DELETE	
FROM	#tmp


INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_3]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_3]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


-- EAP
DELETE	
FROM	#tmp


INSERT	INTO #tmp

SELECT	PersonsMapperID
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] 	= 	@intJobsID
AND		[ELIG_4]		=	'46'
AND		[ProcessOrder] 	= 	2
AND		[ErrorFlag]		IS	NULL
GROUP BY
		PersonsMapperID
HAVING	
		COUNT(*) = 1


UPDATE	DOD
SET		[ELIG_4]	=	'C'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
		INNER JOIN #tmp AS t 	ON	t.[PersonsMapperID]	=	DOD.[PersonsMapperID]
WHERE	[mapJobsID] = @intJobsID


drop table #tmp


UPDATE	DOD
SET		[ELIG_1]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_1]	=	'46'


UPDATE	DOD
SET		[ELIG_2]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_2]	=	'46'


UPDATE	DOD
SET		[ELIG_3]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_3]	=	'46'


UPDATE	DOD
SET		[ELIG_4]	=	'E'
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = @intJobsID
AND		[ELIG_4]	=	'46'


UPDATE	DOD
SET		[PLAN_1]	=
			CASE
--				WHEN [PLAN_1] IN ('1', '2', '3', '9', '10', '20') 	THEN 'MEDICAL HMO'
--				WHEN [PLAN_1] IN ('4', '5') 						THEN 'MEDICAL POS'
--				WHEN [PLAN_1] IN ('6', '7', '8') 					THEN 'MEDICAL PPO'
--				WHEN [PLAN_1] IN ('9', '10', '20', '29', '31', '32') 	THEN 'MEDICAL HMO'
--				WHEN [PLAN_1] IN ('36', '37') 							THEN 'MEDICAL PPO'
			-- UPDATED PER TD #2228
				WHEN [PLAN_1] IN ('20', '29', '31', '32') 	THEN 'AETNAMEDHMO MED'
				WHEN [PLAN_1] IN ('36', '37') 				THEN 'AETNAMEDPPO MED'
				WHEN [PLAN_1] IN ('9', '10') 				THEN 'KAISER  HMO'

				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_1]	IS 	NOT NULL


UPDATE	DOD
SET		[PLAN_2]	=
			CASE
--				WHEN [PLAN_2] IN ('1', '2', '4', '5', '6', '7', '9', '97', '98') 	THEN 'DENTAL  PDO'
--				WHEN [PLAN_2] IN ('3', '8', '10', '11', '20') 						THEN 'DENTAL  PT'
				WHEN [PLAN_2] IN ('9', '10', '29', '31', '36', '37', '97', '98') 	THEN 'DENTAL  PDO'
				WHEN [PLAN_2] IN ('11', '20', '32') 								THEN 'DENTAL  PT'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_2]	IS 	NOT NULL


UPDATE	DOD
SET		[PLAN_3]	=
			CASE
--				WHEN [PLAN_3] IN ('1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '20') THEN 'VISION  VSP'
				WHEN [PLAN_3] IN ('9', '10', '20', '29', '31', '32', '36', '37') 	THEN 'VISION  VSP'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_3]	IS 	NOT NULL


UPDATE	DOD
SET		[PLAN_4]	=
			CASE
				WHEN [PLAN_4] = '1' THEN 'EAP     EAP'
				ELSE 'XXX'
			END
FROM	DataOutWescomC05IgoeCOBRA AS DOD
WHERE	[mapJobsID] = 	@intJobsID
AND		[PLAN_4]	IS 	NOT NULL


/*

	Richard W Collins	12/20/04
	Update Elig fields with 'A' for all products when the Control = 0001
	and the MapperID is the Dependent in Campus.  Per ISD revision #2004.05
	
	TNB 20050117 CODECHANGE
	The code below does not do anything since Control = '1' is PQB record
	and it will not contain the eligible information.
	
	Per Eric, if PQB is employee then set the EAP eligible to 'A' since 
	EAP is an employee only product.
*/

/*
-- Elig 1
UPDATE	DataOutWescomC05IgoeCOBRA
SET		ELIG_1 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
		(
			SELECT	SSN
			FROM	DataOutWescomC05IgoeCOBRA
			WHERE	DependentsMapperID = MapperID
			AND		Control = '1'
			AND		mapJobsID = @intJobsID
		)
AND 	ELIG_1 IS NOT NULL
AND		mapJobsID = @intJobsID


-- Elig 2
UPDATE	DataOutWescomC05IgoeCOBRA
SET		ELIG_2 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_2 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 3
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_3 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_3 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 4
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_4 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_4 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 5
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_5 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_5 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 6
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_6 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_6 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 7
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_7 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_7 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 8
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_8 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_8 IS NOT NULL
AND	mapJobsID = @intJobsID

-- Elig 9
UPDATE	DataOutWescomC05IgoeCOBRA
SET	ELIG_9 = 'A'
FROM	DataOutWescomC05IgoeCOBRA
WHERE	SSN In
	(
		SELECT		SSN
		FROM		DataOutWescomC05IgoeCOBRA
		WHERE		DependentsMapperID = MapperID
		AND		Control = '1'
		AND		mapJobsID = @intJobsID
	)
AND 	ELIG_9 IS NOT NULL
AND	mapJobsID = @intJobsID
*/


UPDATE	DO
SET		[ELIG_4] = 'A'
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[PersonsMapperID] = MapperID
AND		[Control] IN ('3', '0003')
AND		[Plan_4] IS NOT NULL


-- TNB 20050117 CODECHANGE
-- Per Eric, there should not be any dependent with EAP. We'll err out that record
UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutWescomC05IgoeCOBRA AS DO
WHERE	[mapJobsID] = @intJobsID
AND		[DependentsMapperID] = MapperID
AND		[Control] IN ('3', '0003')
AND		[Plan_4] IS NOT NULL


/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'DOB', 			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'LOSS_OF_C', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'EVENT_DATE', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'NOTE_DATE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'Q_DATE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'PAY_DUE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START2', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START3', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ORIG_START4', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG-NOTE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'HIRE_DATE', 		101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE1', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE2', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE3', 	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutWescomC05IgoeCOBRA', 'ELIG_DATE4', 	101



IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
		Err People that we have already sent
***********************************************************/
UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutWescomC05IgoeCOBRA AS DO
		INNER JOIN ArchiveDataOutWescomC05IgoeCOBRA AS ADO	ON	ADO.[mapJobsID]		=	DO.[mapJobsID]
															AND	ADO.[MapperID]		=	DO.[MapperID]
															AND	ADO.[RELATION]		=	DO.[RELATION]
															AND	ADO.[CONTROL]		=	DO.[CONTROL]
															AND	ADO.[LOSS_OF_C]		=	DO.[LOSS_OF_C]
															AND	ADO.[EVENT_DATE]	=	DO.[EVENT_DATE]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ErrorFlag] IS NULL
AND		CAST(DO.[CONTROL] AS int) = 1


UPDATE	DO2
SET		[ErrorFlag] = 4
FROM	DataOutWescomC05IgoeCOBRA AS DO1
		INNER JOIN DataOutWescomC05IgoeCOBRA AS DO2	ON	DO2.[mapJobsID]			=	DO1.[mapJobsID]
													AND	DO2.[PersonsMapperID]	=	DO1.[PersonsMapperID]
													AND	CAST(DO2.[CONTROL] AS int) IN (2, 3)
WHERE	DO1.[mapJobsID] = @intJobsID
AND		DO1.[ErrorFlag] = 3
AND		CAST(DO1.[CONTROL] AS int) = 1


/***********************************************************
		UPDATE THE CAMPUS with People that have been sent to COBRA
		Do Not Update the Campus if We are in TEST MODE
***********************************************************/

/**********************************************************************************************	
		Update COBRA Flags in Campus by Population of mapExecuteStatements table
		if we are not running in TEST mode
**********************************************************************************************/
IF(@intTestMode = 0)
	BEGIN
		SET @varLogMsg = 'Set COBRA Flags Logic'
	
		EXEC sp_br_UpdateCOBRAFlags	@intEmployersID,
									@intJobsID,
									@varDOTableName 				= 'DataOutWescomC05IgoeCOBRA',
									@intCOBRAProducts 				= 3, -- # of COBRA Products
									@varAryCOBRARecordIDFieldNames 	= 'TableRecordIDMed,TableRecordIDEAP,TableRecordIDFSA',
									@varErrorFlagFieldName 			= 'ErrorFlag'
	


		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
		
	END
	
	
/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
