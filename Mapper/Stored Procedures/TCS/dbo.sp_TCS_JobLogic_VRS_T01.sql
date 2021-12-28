CREATE PROCEDURE stage.sp_TCS_JobLogic_VRS_T01
						( 
							@intClientID	  	as int, 
							@intJobID    		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode  		as int, 
							@intAuditMode  		as int, 
							@intTrackChanges	as int 
						) 


AS

/******************************************************************
Purpose :	This Proc will run job-specific logic for the TCS feed for VRS

Inputs  :   ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Jeremy Gannaway			10/25/2010

History:	Jeremy Gannaway			06/14/2011
			 - Removed commented out logic
			 - Modified default STD policy for group 30756 from 00588642 to 00588635

Notes:		

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(500)
DECLARE	@vcRegValue				varchar(255)
DECLARE @runDate				datetime
DECLARE @bitUpdateArchive		bit
/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID			int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 20019
	SET		@intJobID 			= 1449
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET @varStoredProc	= 'sp_TCS_JobLogic_VRS_T01'

/******************************************************************
  Set Run Date
*******************************************************************/	
SET @varLogMsg = 'Set Run Date'	

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'JobRunDate',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @runDate = GetDate()
END
ELSE
BEGIN
	SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Get UpdateVSDPArchive Registry Key
*******************************************************************/	
SET @varLogMsg = 'Get UpdateVSDPArchive Registry Key'	

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'UpdateVSDPArchive',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR ISNUMERIC(@vcRegValue) = 0)
BEGIN
	SET @bitUpdateArchive = 0
END
ELSE
BEGIN
	IF(CONVERT(int, @vcRegValue) > 0)
		SET @bitUpdateArchive = 1
	ELSE
		SET @bitUpdateArchive = 0	
END

SET @vcRegValue = NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Set Field35 to NULL (its an unused incremental date field which 
  will make the archive data grow unneccessarily)
*******************************************************************/	
SET @varLogMsg = 'Set Field35 to NULL'	

UPDATE D
SET Field35 = NULL
FROM DataIOGeneric D
WHERE mapJobID = @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Set KeyFields
*******************************************************************/	
SET @varLogMsg = 'Set KeyFields'	

UPDATE D
SET KeyField1 = D.Field8,
	KeyField2 = D.Field8,
	KeyField3 = D.Field8
FROM DataIOGeneric D
WHERE mapJobID = @intJobID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Populate Archived Data
*******************************************************************/	
SET @varLogMsg = 'Populate Archived Data'	

INSERT INTO DataIOGeneric
   (mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID, 	
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22,
	Field23,
	Field24,
	Field25,
	Field26,
	Field27,
	Field28,
	Field29,
	Field30,
	Field31,
	Field32,
	Field33,
	Field34,
	Field35,
	Field36,
	Field37,
	Field38,
	Field39,
	Field40)
SELECT 
	@intJobID,
	@intJobRunLogID,
	1,
	1,
	@intClientID, 
	H.KeyField1,
	H.KeyField2,
	H.KeyField3,
	H.Field1,
	H.Field2,
	H.Field3,
	H.Field4,
	H.Field5,
	H.Field6,
	H.Field7,
	H.Field8,
	H.Field9,
	H.Field10,
	H.Field11,
	H.Field12,
	H.Field13,
	H.Field14,
	H.Field15,
	H.Field16, 
	H.Field17,
	H.Field18,
	H.Field19,
	H.Field20,
	H.Field21,
	H.Field22,
	H.Field23,
	H.Field24,
	H.Field25,
	H.Field26,
	H.Field27,
	H.Field28,
	H.Field29,
	H.Field30,
	H.Field31,
	H.Field32,
	H.Field33,
	H.Field34,
	H.Field35,
	H.Field36,
	H.Field37,
	H.Field38,
	H.Field39,
	H.Field40
FROM ArchiveDataIOGenericHistory H
	LEFT JOIN DataIOGeneric D
		ON H.mapJobID = D.mapJobID
		AND H.KeyField1 = D.KeyField1
		AND H.KeyField2 = D.KeyField2
		AND H.KeyField3 = D.KeyField3
WHERE H.mapJobID = @intJobID
	AND D.KeyField1 IS NULL
	AND H.mapDirectionFlag = 1 
	AND H.mapArchiveIsCurrent = 1

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Archive VSDP Data And Populate DataIOGeneric
*******************************************************************/	
IF (@bitUpdateArchive = 1)
BEGIN
	SET @varLogMsg = 'Archive VSDP Data And Populate DataIOGeneric'	

	EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 1, 1504, 'KeyField1,KeyField2,KeyField3', 1, 1

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
END

/******************************************************************
  TCS Demographic Mapping
*******************************************************************/	
SET @varLogMsg = 'Demographic Mapping'	


UPDATE Demo	
SET 
	EmployeeIDType = 'EEID',
	StreetAddress1 = CASE
		WHEN StreetAddress1 IS NULL THEN 'Missing'
		ELSE StreetAddress1
	END,
	City = CASE
		WHEN City IS NULL THEN 'Missing'
		ELSE City
	END,
	ResidenceStateProvince = CASE
		WHEN ResidenceStateProvince NOT IN ('AL','AK','AS','AZ','AR',
			'CA','CO','CT','DE','DC','FM','FL','GA','GU','HI','ID','IL',
			'IN','IA','KS','KY','LA','ME','MH','MD','MA','MI','MN','MS',
			'MO','MT','NE','NV','NH','NJ','NM','NY','NC','ND','MP','OH',
			'OK','OR','PW','PA','PR','RI','SC','SD','TN','TX','UT','VT',
			'VI','VA','WA','WV','WI','WY') 
				OR ResidenceStateProvince IS NULL THEN 'VA'
		ELSE ResidenceStateProvince
	END,
	PostalCode = CASE
		WHEN PostalCode IS NULL THEN '00000'
		ELSE PostalCode
	END,
	CountryCode = CASE
		WHEN CountryCode IS NULL THEN 'US'
		ELSE CountryCode
	END,	
	EmploymentTerminationDate = NULL
FROM DataIOTCSDemo Demo
WHERE mapClientID = @intClientID
	AND mapJobID = @intJobID
	AND mapDirectionFlag = 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  TCS Coverage Mapping - LTD
*******************************************************************/	
SET @varLogMsg = 'TCS Coverage Mapping - LTD'	
EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/**************************************************************
	  TCS Coverage Mapping - Division (LTD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - Division (LTD)'	
	
	--Set Inbound File Values to NULL
	UPDATE Cov
	SET Division = NULL
	FROM DataIOTCSCoverage Cov		
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'

	--Groups '30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519'
	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')
		AND LEN(Cov.EmployeeID) > 15		

	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car
			ON LEFT(Cov.EmployeeID, 5) + '000' = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		
		AND Cov.Division IS NULL
		
	UPDATE DataIOTCSCoverage
	SET Division = '0999'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Division IS NULL	
		AND LEFT(EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')
	
	--Groups '30756'
	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND LEFT(Cov.EmployeeID, 5) IN ('30756')	
		AND LEN(Cov.EmployeeID) > 15		
		
	UPDATE DataIOTCSCoverage
	SET Division = '0026'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Division IS NULL	
		AND LEFT(EmployeeID, 5) IN ('30756')
		
	--All other groups
	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car
			ON LEFT(Cov.EmployeeID, 5) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Cov.Division IS NULL
		
	UPDATE DataIOTCSCoverage
	SET Division = '0999'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Division IS NULL	

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/**************************************************************
	  TCS Coverage Mapping - Policy (LTD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - Policy (LTD)'	
	
	--Set Inbound File Values to NULL
	UPDATE Cov
	SET Policy = NULL
	FROM DataIOTCSCoverage Cov		
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
	
	--Groups '30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519'
	UPDATE Cov
	SET Policy = car.LTDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		
		AND LEN(Cov.EmployeeID) > 15

	UPDATE Cov
	SET Policy = car.LTDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car
			ON LEFT(Cov.EmployeeID, 5) + '000' = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		

	UPDATE DataIOTCSCoverage
	SET Policy = '00588692'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL	
		AND LEFT(EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')
	
	--Groups '30756'
	UPDATE Cov
	SET Policy = car.LTDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL
		AND LEFT(Cov.EmployeeID, 5) IN ('30756')	
		AND LEN(Cov.EmployeeID) > 15	
		
	UPDATE DataIOTCSCoverage
	SET Policy = '00588642'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL	
		AND LEFT(EmployeeID, 5) IN ('30756')
		
	--All other groups
	UPDATE Cov
	SET Policy = car.LTDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car
			ON LEFT(Cov.EmployeeID, 5) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL
		
	UPDATE DataIOTCSCoverage
	SET Policy = '00588692'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'
		AND Policy IS NULL	
	
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/**************************************************************
	  TCS Coverage Mapping - PEG (LTD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - PEG (LTD)'	
	
	UPDATE DataIOTCSCoverage
	SET PolicyEligibilityGroupClass = CASE
		WHEN Policy NOT IN ('00588628','00588639','00588630','00588631',
			'00588633','00588632','00588690','00588634','00588642','00588643',
			'00588644','00588645','00588647','00588646','00588692','00588648')
			OR Division IN ('0999')
		THEN '999'
		ELSE '001'
	END
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0477'

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
/******************************************************************
  TCS Coverage Mapping - STD
*******************************************************************/	
SET @varLogMsg = 'TCS Coverage Mapping - STD'	
EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	/**************************************************************
	  TCS Coverage Mapping - Division (STD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - Division (STD)'	
	
	--Set Inbound File Values to NULL
	UPDATE Cov
	SET Division = NULL
	FROM DataIOTCSCoverage Cov		
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
	
	--Groups '30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519'
	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		
		AND Cov.Division IS NULL
		AND LEN(Cov.EmployeeID) > 15

	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON LEFT(Cov.EmployeeID, 5) + '000' = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		
		AND Cov.Division IS NULL
		
	UPDATE DataIOTCSCoverage
	SET Division = '0999'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')
		AND Division IS NULL
	
	--Groups '30756'
	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(Cov.EmployeeID, 5) IN ('30756')		
		AND Cov.Division IS NULL
		AND LEN(Cov.EmployeeID) > 15
		
	UPDATE DataIOTCSCoverage
	SET Division = '0026'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(EmployeeID, 5) IN ('30756')
		AND Division IS NULL
		
	--All other groups
	UPDATE Cov
	SET Division = car.Division
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car
			ON LEFT(Cov.EmployeeID, 5) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND Cov.Division IS NULL
		
	UPDATE DataIOTCSCoverage
	SET Division = '0999'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND Division IS NULL	

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	/**************************************************************
	  TCS Coverage Mapping - Policy (STD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - Policy (STD)'	
	
	--Set Inbound File Values to NULL
	UPDATE Cov
	SET Policy = NULL
	FROM DataIOTCSCoverage Cov		
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		
	--Groups '30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519'
	UPDATE Cov
	SET Policy = car.STDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		
		AND LEN(Cov.EmployeeID) > 15
		AND Policy IS NULL
	
	UPDATE Cov
	SET Policy = car.STDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON LEFT(Cov.EmployeeID, 5) + '000' = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(Cov.EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')		
		AND Policy IS NULL

	UPDATE DataIOTCSCoverage
	SET Policy = '00588691'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND Policy IS NULL	
		AND LEFT(EmployeeID, 5) IN ('30511', '30512', '30513', '30514', '30515', '30516', '30517', '30518', '30519')
	
	--Groups '30756'
	UPDATE Cov
	SET Policy = car.STDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car			
			ON RTRIM(LEFT(Cov.EmployeeID, 5) + SUBSTRING(Cov.EmployeeID, 16, 3)) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND LEFT(Cov.EmployeeID, 5) IN ('30756')	
		AND LEN(Cov.EmployeeID) > 15
		AND Policy IS NULL	
		
	UPDATE DataIOTCSCoverage
	SET Policy = '00588635'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND Policy IS NULL	
		AND LEFT(EmployeeID, 5) IN ('30756')
		
	--All other groups
	UPDATE Cov
	SET Policy = car.STDPolicy
	FROM DataIOTCSCoverage Cov		
		INNER JOIN carVRSTCSMapping car
			ON LEFT(Cov.EmployeeID, 5) = car.AgencyNumber
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND Policy IS NULL
		
	UPDATE DataIOTCSCoverage
	SET Policy = '00588691'
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'
		AND Policy IS NULL	
	
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
	
	/**************************************************************
	  TCS Coverage Mapping - PEG (STD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - PEG (STD)'		
	
	--Create Temp Table to hold fields required for PEG Mapping
	CREATE TABLE #pegMap
	(
		EmployeeID	varchar(20),
		EmployeeTaxpayerID varchar(9),
		OrigHireDate varchar(10),
		HireDate varchar(10),
		StateMonths float,
		MonthsOfService float
	)
	
	--Fill Temp Table
	INSERT INTO #pegMap (EmployeeID, EmployeeTaxpayerID, OrigHireDate, HireDate, StateMonths, MonthsOfService)
	SELECT DISTINCT
		Demo.EmployeeID,
		DI.Field8,
		CASE
			WHEN DI.Field26 IS NULL OR DI.Field25 IS NULL THEN NULL
			ELSE CONVERT(varchar, LEFT(DI.Field25, 4) - (DI.Field26 + 5)) + RIGHT(DI.Field25, 4)
		End,
		Demo.HireDate,
		CASE
			WHEN Demo.HireDate IS NULL THEN 0.00
			ELSE DATEDIFF(d, CONVERT(DATETIME, Demo.HireDate), @runDate)/365.25 * 12
		END,
		NULL
	FROM DataIOTCSDemo Demo
		LEFT JOIN DataIOGeneric DI
			ON DI.mapJobID = Demo.mapJobID			
			AND DI.Field8 = Demo.EmployeeTaxpayerID
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 0
	
	--Additional Temp Table Mappings
	UPDATE p
	SET MonthsOfService = CASE 
		WHEN DI.Field3 >= 10000 AND DI.Field3 <= 89999 AND ISDATE(OrigHireDate) = 1 
			THEN DATEDIFF(d, CONVERT(DATETIME, OrigHireDate), @runDate)/365.25 * 12
		WHEN ISDATE(DI.Field24) = 1
			THEN DATEDIFF(d, CONVERT(DATETIME, DI.Field24), @runDate)/365.25 * 12
		ELSE 0.00
	END			
	FROM #pegMap p
		INNER JOIN DataIOGeneric DI
			ON p.EmployeeTaxpayerID = DI.Field8
	WHERE DI.mapJobID = @intJobID
		AND DI.mapClientID = @intClientID
		AND DI.mapDirectionFlag = 1
		
	UPDATE p
	SET MonthsOfService = 0	
	FROM #pegMap p		
	WHERE MonthsOfService IS NULL		
	
	--Map PEG to Coverage Table
	UPDATE Cov
	SET PolicyEligibilityGroupClass = CASE
		WHEN Policy NOT IN ('00588635','00588636','00588637','00588638',
			'00588639','00588640','00588691','00588641','00588642') 
			OR Division IN ('0999')
		THEN '999'
		WHEN DATEDIFF(d, CONVERT(DATETIME, '07/01/2009'), CONVERT(DATETIME, p.HireDate)) >= 0
		THEN CASE
				WHEN StateMonths < 12 THEN '088'
				WHEN StateMonths >= 12 AND StateMonths < 60 THEN '009'
				WHEN StateMonths >= 60 AND MonthsOfService >= 60 AND MonthsOfService < 120 THEN '010'
				WHEN StateMonths >= 60 AND MonthsOfService >= 120 AND MonthsOfService < 180 THEN '011'
				WHEN StateMonths >= 60 AND MonthsOfService >= 180 THEN '012'
			END
		ELSE CASE
				WHEN MonthsOfService < 60 THEN '001'
				WHEN MonthsOfService >= 60 AND MonthsOfService < 120 THEN '002'
				WHEN MonthsOfService >= 120 AND MonthsOfService < 180 THEN '003'
				WHEN MonthsOfService >= 180 THEN '004'
			END
		END	
	FROM DataIOTCSCoverage Cov		
		INNER JOIN #pegMap p
			ON Cov.EmployeeID = p.EmployeeID
	WHERE Cov.mapClientID = @intClientID
		AND Cov.mapJobID = @intJobID
		AND Cov.mapDirectionFlag = 0
		AND Cov.Product = '0469'
	
	DROP TABLE #pegMap
	
	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	
	
	/**************************************************************
	  TCS Coverage Mapping - Earnings (STD)
	***************************************************************/	
	SET @varLogMsg = 'TCS Coverage Mapping - Earnings (STD)'	
	
	UPDATE DataIOTCSCoverage
	SET Earnings = REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY, Earnings)/100)*12/52,2)),'.',''),8), ' ', '0')
	WHERE mapClientID = @intClientID
		AND mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND Product = '0469'

	IF @@ERROR != 0 
		BEGIN
			SET		@intError = 1
			GOTO 	ERRORHANDLER
		END

	EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
/**************************************************************
  TCS Coverage Mapping - EffectiveDateofEmployeeCoverage
***************************************************************/	
SET @varLogMsg = 'TCS Coverage Mapping - EffectiveDateofEmployeeCoverage'	

UPDATE DataIOTCSCoverage
SET EffectiveDateofEmployeeCoverage = CASE													
	WHEN DateDiff(d, Convert(DateTime,'01/01/2004'), Convert(DateTime,EffectiveDateofEmployeeCoverage)) > 0
		THEN EffectiveDateofEmployeeCoverage		 
	ELSE '01/01/2004'
END
WHERE mapClientID = @intClientID
	AND mapJobID = @intJobID
	AND mapDirectionFlag = 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Error Out Employees with Invalid Employee Status
*******************************************************************/	
SET @varLogMsg = 'Error Out Employees with Invalid Employee Status'	

UPDATE Demo	
SET mapErrorCode = 99
FROM DataIOTCSDemo Demo
WHERE mapClientID = @intClientID
	AND mapJobID = @intJobID
	AND mapDirectionFlag = 0
	AND EmploymentStatus NOT IN ('ACT','LOA')	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Update Timestamp in Header
*******************************************************************/	
SET @varLogMsg = 'Update Timestamp in Header'	

UPDATE H	
SET ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'
FROM DataIOTCSHeader H
WHERE mapClientID = @intClientID
	AND mapJobID = @intJobID
	AND mapDirectionFlag = 0

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Update Trailer Counts
*******************************************************************/	
SET @varLogMsg = 'Update Trailer Counts'	

EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID 

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState 		@intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
