CREATE PROCEDURE [dbo].[sp_834_FieldConversion_Halifax]
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :   This Proc will convert fields in for the 834

Inputs  :   EmployersID, JobID
		
Returns :   None

Authors	:   Christopher Richards		7/17/2003

History:	
	njohnson	04/02/2004
	Added logic to only send INS09 (Student Status Code) for Products
	that have Student Age rules.  Also added code to NOT send PER, N3 or N4
	segments for dependents whose address is the same as the subscriber's.

	njohnson 	04/12/2004
	Added logic to the PER (Member Comm numbers) to NOT create an 'EX' (extension)
	record by truncating the first 10 characters of a PER element if the element
	is 'EM' (email).

	rcollins	05/07/2004
	Added code to replace @varWhereClause1, @varWhereClause2, 
	@varFromClause1, @varFromClause2, from Dynamic @sql String

	njohnson	05/21/2004
	Added code for registry keys DTP303MinDate, DTP348MinDate, and DTP349MinDate

	rcollins	07/8/2004
	Added code to include in file PER records for Dependents with different Home phone or 	 
        Work phone with the 'Same Address as Subscriber' is selected in Campus 

	njohnson	7/19/2004	
	Fixed bug in INS09_Student_Status_Code logic.

	rcollins	7/20/2004
	Fixed bug in varWhereClause1,2 and varFromClause1,2 not having leading @	
	
	rcollins	08/23/2004
	Added code for updating subscribers INS02 element to 18 when INS02 <> 18.
	
	rcollins	03/11/2005
	Added conversion to map CA as Country code for Canadian providences
	
	rcollins	04/04/2005
	Trimmed country code to 3 characters per TD #3690
	
	rcollins	06/06/2005
	Fixed another bug in the INS09 student status code where the age calculation
	was not working at the end of the age range in some cases.  TD #4133
	
	rcollins	07/05/2005
	Changes per TD #3982
	*	If CountryCode is not blank, USA or Canada then Blank State field
	*	Blank phone number / email once formatted if not valid
	*  	Remove punctuation, blanks and hyphen from zip code and ensure zip code is less than 9 characters (Done on 3/18/2005)
	*	Blank INS08 and HD05 if INS01 != 'Y'
	
	rcollins	08/04/2005	
	Per TD #3982
	* INS08 does not have to be blank for the dependents. (INS01 != 'Y')

	Jason Carden	11/8/2005
	Per TD #436
	- Added logic to check minimum length requirements for NM109 and padd
	  with zeros.
	  
	Bobby Viall		05/11/2007
	Per TD #2289
		Send2100CUniqueAddress Job Registry Code  
		Code will send 2100C addresses that do not match 2100A addresses when Send2100CUniqueAddress = 1
		
	Bobby Viall		06/26/2007
	Per TD #2392
		Send 2100C Unique Addresses when no Nulls in PersonAdditionalInfoCampus
		
	Richard Collins	07/31/2007
		Added DP Logging
		
	Bobby Viall 	08/21/2007
 	Per TD #2469
 		Moved 2100C Unique Addresses code to precede zipcode reformatting (TD #3982)
 
	Bobby Viall 	08/29/2007
 	Per TD #2477
 		Added logic to keep PAI addresses from being used if any part of them are null
 		
	rcollins		03/03/2008
	TD #2891
	Rewrote Student Age Logic for better performance

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@varRMDashOF	varchar(255)
DECLARE	@varHD01Term	varchar(255)
DECLARE	@varAllUpper	varchar(255)

DECLARE	@uTempMapperID	uniqueidentifier
DECLARE	@intCount		int

-- Added Declares on 5/7/04
DECLARE @varWhereClause1			varchar(255)
DECLARE	@varWhereClause2			varchar(255)
DECLARE	@varFromClause1				varchar(255)
DECLARE	@varFromClause2				varchar(255)
-- End Added Declare mod 5/7/04

DECLARE @varSelect 		Varchar(1000)
DECLARE @vcMsg 		Varchar(1000)

DECLARE @intLogLoadID as int 
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*************************************************************************
	Get Disable Phone logic registry key
*************************************************************************/

DECLARE @DisablePhoneNumberValidation as int 
DECLARE @vcRegValue VARCHAR(255)  

EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'DisablePhoneNumberValidation',  	
							@vcRegValue OUTPUT

Set @DisablePhoneNumberValidation = IsNull(@vcRegValue,0)



/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT


SET @varStoredProc = 'sp_834_FieldConversion'
SET @varLogMsg = 'Starting 834 Field Conversions'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  


/*************************************************************************
	Replace the SSN dashes in REF
*************************************************************************/
SET @varLogMsg = 'Replace the SSN dashes in REF'

EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'RemoveDashesFromOF',  	
							@varRMDashOF OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  							


SET @varLogMsg = 'Replace the SSN dashes REF RMDashOF = ' + ISNULL(@varRMDashOF,'')
IF	@varRMDashOF IS NOT NULL
	IF	LTRIM(RTRIM(@varRMDashOF)) = '1'
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 10, 'DataOut834REF', 'REF02_Reference_Ident', '-', ''

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  							

/*************************************************************************
	Date Formats
*************************************************************************/
SET @varLogMsg = 'Date Format DTP'

EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, 'DataOut834DTP', 'DTP03_Date_Time_Period', 112
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  							
	
SET @varLogMsg = 'Date Format DMG'	
EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, 'DataOut834DMG', 'DMG02_Date_Time_Period', 112
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  							
	
	
/*************************************************************************
	Replace the SSN dashes in NM1
*************************************************************************/
SET @varLogMsg = 'Replace the SSN dashes in NM1'

SET		@varRMDashOF = NULL
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'RemoveDashesFromNM109',  	
							@varRMDashOF OUTPUT
							
SET @varLogMsg = 'Replace the SSN dashes NM1 RMDashOF = ' + ISNULL(@varRMDashOF,'')
IF	@varRMDashOF IS NOT NULL
	IF	LTRIM(RTRIM(@varRMDashOF)) = '1'
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 15, 'DataOut834NM1', 'NM109_ID_Code', '-', ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  							
		

/*************************************************************************
	UpdateHD01To024Where349Term Logic
*************************************************************************/
SET @varLogMsg = 'UpdateHD01To024Where349Term Logic'

EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'UpdateHD01To024Where349Term',  	
							@varHD01Term OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  							
	


IF	@varHD01Term IS NOT NULL
	IF	LTRIM(RTRIM(@varHD01Term)) = '1'
		BEGIN
			SET @varLogMsg = 'UpdateHD01To024Where349Term = ' + ISNULL(@varHD01Term,'')
			
			UPDATE	DO
			SET		HD01_Maintenance_Type_Code = '024'
			FROM	DataOut834HD DO
					INNER JOIN DataOut834DTP DODTP
						ON DO.mapJobsID = DODTP.mapJobsID
						AND DO.MapperID = DODTP.MapperID
			WHERE	DO.mapJobsID = @intJobsID
			AND		DO.mapSegmentID = 47
			AND		DO.mapSegmentID = 48
			AND		DODTP.DTP01_Date_Time_Qualifier = '349'
			AND		DODTP.DTP03_Date_Time_Period IS NOT NULL
			AND		DO.HD01_Maintenance_Type_Code = '030'
				EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
		END		
		
		--EXEC sp_br_Seg_ReplaceField	@intJobsID, 15, 'DataOut834NM1', 'NM109_ID_Code', '-', ''


/*************************************************************************
	Convert the File to all UPPER case
*************************************************************************/
SET @varLogMsg = 'Convert the File to all UPPER case'
EXEC	sp_mapGetDBRegValue @intEmployersID, 
							@intJobsID, 
							'AllUpper',  	
							@varAllUpper OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	
SET @varLogMsg = 'Convert the File to all UPPER case AllUpper = ' + ISNULL(@varAllUpper,'')

IF	@varAllUpper IS NOT NULL
	IF	LTRIM(RTRIM(@varAllUpper)) = '1'
		EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID,'UPPER'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									

/*************************************************************************
	Twins Logic in INS
*************************************************************************/
--Order the INS17
SET @varLogMsg = 'Twins Logic in INS - Create #tmpTwins'

CREATE TABLE #tmpTwins
	(
	mapJobsID				int,
	PersonsMapperID 		uniqueidentifier,
	DMG02_Date_Time_Period	varchar(75)
	)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	
SET @varLogMsg = 'Twins Logic in INS - Populate #tmpTwins'

INSERT INTO #tmpTwins
SELECT	mapJobsID,
		PersonsMapperID,
		DMG02_Date_Time_Period
FROM	DataOut834DMG
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 19
AND		DependentsMapperID IS NOT NULL
AND		DMG02_Date_Time_Period IS NOT NULL
GROUP BY
		mapJobsID,
		PersonsMapperID,
		DMG02_Date_Time_Period
HAVING COUNT(DMG02_Date_Time_Period) > 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	

SET @varLogMsg = 'Cursor Through all Twins - Start'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	
DECLARE Csr CURSOR FAST_FORWARD FOR
SELECT 	DO.PersonsMapperID, DO.MapperID
FROM    DataOut834DMG DO
		INNER JOIN #tmpTwins T
			ON DO.mapJobsID = T.mapJobsID
			AND	DO.PersonsMapperID = T.PersonsMapperID
			AND	DO.DMG02_Date_Time_Period = T.DMG02_Date_Time_Period
WHERE   DO.mapJobsID = @intJobsID
AND		DO.mapSegmentID = 19
AND		DO.DependentsMapperID IS NOT NULL
ORDER BY 
		DO.PersonsMapperID, 
		DO.MapperID

DECLARE	@uPersonsMapperID uniqueidentifier, 
		@uMapperID uniqueidentifier

SET NOCOUNT ON
OPEN Csr
FETCH NEXT FROM Csr INTO @uPersonsMapperID, @uMapperID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	
    	IF	@uTempMapperID IS NULL
    		BEGIN
    			SET	@uTempMapperID = @uPersonsMapperID
    			SET	@intCount = 0
    		END
  		IF	@uTempMapperID = @uPersonsMapperID
  			SET	@intCount = @intCount + 1
  		IF	@uTempMapperID != @uPersonsMapperID
    		BEGIN
    			SET	@uTempMapperID = @uPersonsMapperID
    			SET	@intCount = 1
    		END
  			
    	UPDATE	DO
    	SET		INS17_Number = @intCount
    	FROM	DataOut834INS DO
    	WHERE	mapJobsID = @intJobsID
    	AND		mapSegmentID = 9
    	AND		MapperID = @uMapperID

    END
    FETCH NEXT FROM Csr INTO @uPersonsMapperID, @uMapperID
    
END
CLOSE Csr
DEALLOCATE Csr

SET @varLogMsg = 'Cursor Through all Twins - End'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									

--Update INS for Surviving Spouse
/*
UPDATE	DO
SET		INS04_Maintain_Reason_Code = '11',
		INS05_Benefit_Status_Code = 'S'
FROM	DataOut834INS DO
		INNER JOIN DataOut834INS DOEM 
			ON DO.PersonsMapperID = DOEM.MapperID
			AND	DO.mapSegmentID = DOEM.mapSegmentID
		INNER JOIN DataOutBAFFDependentCoverage DC 
			ON DO.MapperID = DC.MapperID
WHERE	DO.mapJobsID = @intJobsID
AND		DO.mapSegmentID = 9
AND		DO.INS01_Yes_No_Cond_Resp_Code = 'N'
AND		DOEM.INS01_Yes_No_Cond_Resp_Code = 'Y'
AND		DC.CoverageEndDate IS NULL	--Active Dependent Coverage
AND		DOEM.INS12_Date_Time_Period IS NOT NULL	--The Employee is Dead
*/


SET @varLogMsg = 'Remove the D8 in the INS if there is no Death Date'

UPDATE	DO
SET		INS11_Date_Time_Format_Qual = NULL
FROM	DataOut834INS DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 9
AND		INS12_Date_Time_Period IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	

SET @varLogMsg = 'Remove NM108 where NM109 is null (SSN)'

UPDATE	DO
SET		NM108_ID_Code_Qualifier = NULL
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 15
AND		NM109_ID_Code IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									

SET @varLogMsg = 'Remove PCP if there is none'

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 53
AND		NM109_ID_Code IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	
--Check if field length for NM109 is less than minimum field requirement.  If so, pad with zeros. 
SET @varLogMsg = 'Check if field length for NM109 is less than minimum field requirement.  If so, pad with zeros. '

UPDATE	DO
SET NM109_ID_Code = 
	CASE LEN(NM109_ID_Code)
		WHEN 0 THEN '00'
		WHEN 1 THEN '0' + NM109_ID_Code
	END
FROM	DataOut834NM1 DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID = 53
AND		LEN(NM109_ID_Code) < 2
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1  									
	

SET @varLogMsg = 'Remove LX in NM1 is not in file'

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834LX DO
		INNER JOIN DataOut834NM1 DO1
			ON DO.mapJobsID = DO1.mapJobsID
			AND	DO.MapperID = DO1.MapperID
			AND DO.LoopRepeatCount = DO1.LoopRepeatCount
WHERE	DO.mapJobsID = @intJobsID
AND		DO.mapSegmentID = 52
AND		DO1.mapSegmentID = 53
AND		DO1.IncludeInFile = 99
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


SET @varLogMsg = 'Fix Loop 2000 DTP Segments'

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834DTP DO
WHERE	mapJobsID = @intJobsID
AND		mapSegmentID IN (14,48)
AND		DTP01_Date_Time_Qualifier IN ('337','357')
AND		DTP03_Date_Time_Period IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	

SET @varLogMsg = 'Update the QQ items or the MemberID IS NULL'

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834REF DO
WHERE	mapJobsID = @intJobsID
AND		(
			(
				mapSegmentID = 13
			AND	(
					REF02_Reference_Ident IS NULL
				OR	REF02_Reference_Ident = '0'
				)
			)
		OR
			(
				mapSegmentID = 12
			AND	REF02_Reference_Ident IS NULL
			)
		)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
if @DisablePhoneNumberValidation = 0 
	BEGIN

	SET @varLogMsg = 'Blank Out invalid phone # by checking length PER03,PER04'

	UPDATE	DO
	SET		DO.[PER03_Comm_Number_Qual] 	= NULL,
			DO.[PER04_Comm_Number] 			= NULL
	FROM	DataOut834PER DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		LEN(DO.[PER04_Comm_Number]) <12
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	

	SET @varLogMsg = 'Blank Out invalid phone # by checking length PER05,PER06'

	UPDATE	DO
	SET		DO.[PER05_Comm_Number_Qual] 	= NULL,
			DO.[PER06_Comm_Number] 			= NULL
	FROM	DataOut834PER DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		LEN(DO.[PER04_Comm_Number]) <12
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	SET @varLogMsg = 'Blank Out invalid phone # by checking length PER07,PER08'

	UPDATE	DO
	SET		DO.[PER07_Comm_Number_Qual] 	= NULL,
			DO.[PER08_Comm_Number] 			= NULL
	FROM	DataOut834PER DO
	WHERE	DO.[mapJobsID] = @intJobsID
	AND		LEN(DO.[PER04_Comm_Number]) <12
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	SET @varLogMsg = 'Update Communication Numbers PER07,PER08'

	UPDATE	DO
	SET		PER07_Comm_Number_Qual = NULL,
			PER08_Comm_Number = NULL
	FROM	DataOut834PER DO
	WHERE	mapJobsID = @intJobsID
	AND		PER08_Comm_Number IS NULL
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	END


SET @varLogMsg = 'Update Communication Numbers FX to WP position'

UPDATE	DO
SET		PER05_Comm_Number_Qual = PER07_Comm_Number_Qual,
		PER06_Comm_Number = PER08_Comm_Number,
		PER07_Comm_Number_Qual = NULL,
		PER08_Comm_Number = NULL
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER06_Comm_Number IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
	
SET @varLogMsg = 'Update Communication Numbers WP to HP position'

UPDATE	DO
SET		PER03_Comm_Number_Qual = PER05_Comm_Number_Qual,
		PER04_Comm_Number = PER06_Comm_Number,
		PER05_Comm_Number_Qual = PER07_Comm_Number_Qual,
		PER06_Comm_Number = PER08_Comm_Number,
		PER07_Comm_Number_Qual = NULL,
		PER08_Comm_Number = NULL
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER04_Comm_Number IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
SET @varLogMsg = 'Remove PER if no Numbers'

UPDATE	DO
SET		IncludeInFile = 99
FROM	DataOut834PER DO
WHERE	mapJobsID = @intJobsID
AND		PER04_Comm_Number IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
if @DisablePhoneNumberValidation = 0
	BEGIN	
		--Finalize the Phone Number information
		SET @varLogMsg = 'Finalize the Phone Number information PER04'
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 16, 'DataOut834PER', 'PER04_Comm_Number', '-', ''
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
		SET @varLogMsg = 'Finalize the Phone Number information PER06'	
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 16, 'DataOut834PER', 'PER06_Comm_Number', '-', ''
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
		SET @varLogMsg = 'Finalize the Phone Number information PER08'		
		EXEC sp_br_Seg_ReplaceField	@intJobsID, 16, 'DataOut834PER', 'PER08_Comm_Number', '-', ''
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	
		SET @varLogMsg = 'Move HP back one position if there is a Phone Extension'

		UPDATE	DO
		SET		PER04_Comm_Number = LEFT(PER04_Comm_Number,10),
				PER05_Comm_Number_Qual = 'EX',
				PER06_Comm_Number = RIGHT(PER04_Comm_Number,LEN(PER04_Comm_Number)-10),
				PER07_Comm_Number_Qual = PER05_Comm_Number_Qual,
				PER08_Comm_Number = PER06_Comm_Number
		FROM	DataOut834PER DO
		WHERE	mapJobsID = @intJobsID
		AND		LEN(PER04_Comm_Number) > 10
		AND		PER04_Comm_Number IS NOT NULL
		AND  PER03_Comm_Number_Qual != 'EM'   -- line added njohnson 4/12/04
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
	
		SET @varLogMsg = 'Move WP back one position if there is a Phone Extension'

		UPDATE	DO
		SET		PER06_Comm_Number = LEFT(PER06_Comm_Number,10),
				PER07_Comm_Number_Qual = 'EX',
				PER08_Comm_Number = RIGHT(PER06_Comm_Number,LEN(PER06_Comm_Number)-10)
		FROM	DataOut834PER DO
		WHERE	mapJobsID = @intJobsID
		AND		LEN(PER06_Comm_Number) > 10
		AND		PER06_Comm_Number IS NOT NULL
		AND  PER05_Comm_Number_Qual != 'EM'   -- line added njohnson 4/12/04
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
		SET @varLogMsg = 'Move WP back one position if there is a Phone Extension PER08'	
	
		UPDATE	DO
		SET		PER08_Comm_Number = LEFT(PER08_Comm_Number,10)
		FROM	DataOut834PER DO
		WHERE	mapJobsID = @intJobsID
		AND		LEN(PER08_Comm_Number) > 10
		AND		PER08_Comm_Number IS NOT NULL
		AND  PER07_Comm_Number_Qual != 'EM'   -- line added njohnson 4/12/04
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	END

DECLARE
    @intTablesID		int, 
    @varTableName		varchar(255),
	@varFieldName		varchar(255), 
	@intFieldOrder		int,
	@intLength			int, 
	@intMinLength		int, 
	@intRequiredID		int,
	@intFieldTypeID		int, 
	@intDataElementID	int

/***** Convert the Dates ********/

SET @varLogMsg = 'Date Conversion Cursor Start'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
DECLARE CsrSegments CURSOR FAST_FORWARD FOR
SELECT	DISTINCT 
		T.mapTablesID, 
		TableName, 
		FieldName, 
		FieldOrder, 
		Length, 
		MinLength, 
		mapRequiredID,
		mapFieldTypeID, 
		mapDataElementID
FROM	mapJobsSegment JS
		INNER JOIN mapSegment S 
					ON JS.mapSegmentID = S.mapSegmentID
		INNER JOIN mapTables T 
					ON S.mapTablesID = T.mapTablesID
		INNER JOIN mapFieldFormats FF 
					ON T.mapTablesID = FF.mapTablesID
WHERE	JS.mapJobsID = @intJobsID
AND		mapFieldTypeID IS NOT NULL
AND		mapFieldTypeID in (4,5)
ORDER BY T.mapTablesID, FieldOrder

SET NOCOUNT ON
OPEN CsrSegments
FETCH NEXT FROM CsrSegments INTO @intTablesID, @varTableName, @varFieldName, @intFieldOrder, @intLength, 
									@intMinLength, @intRequiredID, @intFieldTypeID, @intDataElementID
WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	
    	IF	@intFieldTypeID = 5	--This is a Date
    		BEGIN
    		
    		IF @intDataElementID = 373
			    EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, @varTableName, @varFieldName, 112	--8 digit date
			IF	@intDataElementID = 10008
			    EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, @varTableName, @varFieldName, 12	--6 digit date
			 
			END
		
		IF	@intFieldTypeID = 4
			BEGIN
			
			IF	@intDataElementID = 1251
			    EXEC sp_br_ChangeDateFormat_For_Job @intJobsID, @varTableName, @varFieldName, 112	--8 digit date
			   
			END

		    	

    END
    FETCH NEXT FROM CsrSegments INTO @intTablesID, @varTableName, @varFieldName, @intFieldOrder, @intLength, 
    									@intMinLength, @intRequiredID, @intFieldTypeID, @intDataElementID
    
END
CLOSE CsrSegments
DEALLOCATE CsrSegments

SET @varLogMsg = 'Date Conversion Cursor End'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


/***********************************************************

	TD #2891

	Student Age logic revision - Removed any Dynamic SQL 
	due to performance problems.

************************************************************/

-- Select into #Age Table
SELECT  P.EmployersID, P.EmployerKey as ProductBAFFCode, 
		O.EmployerKey as OptionBAFFCode, O.StudentAge, O.NonStudentAge
		INTO #Age
	FROM camProducts P 
	INNER JOIN camOptions O ON P.EmployersID = O.EmployersID AND P.ProductsID = O.ProductsID

SET @varLogMsg = 'INS09 (Student Status Code) Load #Age Table'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

-- Select into #StudentAges Table	
SELECT	MapperID, dbo.CalcAge (Cast(DateOfBirth as datetime), getdate()) as Age into #StudentAges
FROM	DataOutSingleBAFFDependents 

SET @varLogMsg = 'INS09 (Student Status Code) Load #StudentAges Table'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
UPDATE 	DO 
SET 	INS09_Student_Status_Code = NULL
FROM	DataOut834INS DO
		INNER JOIN DataOut834HD HD
			ON HD.MapperID = DO.MapperID
		INNER JOIN #StudentAges SA
			ON	SA.MapperID = DO.MapperID
		INNER JOIN #Age Age
				ON  HD.ProductBAFFCode = Age.ProductBAFFCode
				AND HD.OptionBAFFCode = Age.OptionBAFFCode
		INNER JOIN DataOutSingleBAFFDependents BAFFDE 
				ON 	BAFFDE.MapperID = DO.MapperID 
WHERE	(SA.Age >= Age.StudentAge OR SA.Age < Age.NonStudentAge OR BAFFDE.DependentRelationID IN (2, 43, 44)) 
AND		DO.mapJobsID = @intJobsID

SET @varLogMsg = 'INS09 (Student Status Code) Update'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
DROP TABLE #Age
DROP TABLE #StudentAges


SET @varLogMsg = 'INS09 (Student Status Code) Drop Temp Tables'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	

/***********************************************************

	End TD #2891

************************************************************/	
----------------------------------------------------------
	-- Removed due to TD #2891
/* 
	Only send INS09 (Student Status Code) for Products
	that have Student Age rules.  Ties back to the camOptions table, 
	and since we don't know the actual ProductID or OptionID we use the 
	From and Where Clause that Dynamic Mapping uses.  DM, by default sets this 
	segment to the Student Status, so all we do here is null out the records
	for whom the rule does not apply.
*/

/*
DECLARE @sql varchar(8000)
DECLARE @FromClause varchar(5000)
DECLARE @WhereClause varchar(5000)

SET @varLogMsg = 'INS09 (Student Status Code) for Products with Student Age Rules Start'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

-- Get the FROM and WHERE Clauses for this Job (returns Default if not overridden)
SELECT TOP 1 @FromClause = C_FROM.FromWhereClause, @WhereClause = C_WHERE.FromWhereClause
FROM mapDMTableClause TC
INNER JOIN mapDMClause C_FROM ON TC.mapDMFromClauseID = C_FROM.mapDMClauseID
INNER JOIN mapDMClause C_WHERE ON TC.mapDMWhereClauseID = C_WHERE.mapDMClauseID
WHERE TC.mapDMTableID = 2
AND TC.mapJobsID in (-1, @intJobsID)
ORDER BY TC.mapJobsID DESC

-- Build The SQL String
set @sql = 'Update DO Set DO.INS09_Student_Status_Code=null'
	 + ' 

		@FromClause '
	+ '
INNER JOIN (
	SELECT  P.EmployersID, ''ProductsBAFFCode''=P.EmployerKey, 
		''OptionsBAFFCode''=O.EmployerKey, O.StudentAge, O.NonStudentAge
	FROM camProducts P 
	INNER JOIN camOptions O ON P.EmployersID = O.EmployersID AND P.ProductsID = O.ProductsID
--	WHERE ISNULL(O.StudentAge,0) <> 0
--	AND ISNULL(O.NonStudentAge,0) <> 0
) Age 
ON  BAFFEM.mapEmployersID = Age.EmployersID 
AND BAFFEC.ProductsID = Age.ProductsBAFFCode
AND BAFFEC.OptionsID = Age.OptionsBAFFCode

INNER JOIN DataOut834INS DO
	ON  DO.DependentsMapperID = BAFFDE.MapperID 
	AND DO.mapJobsID = @intJobsID 

'

 + ' @WhereClause '
 + '

 
AND 	(dbo.CalcAge (Cast(BAFFDE.DateOfBirth as datetime), getdate()) >= Age.StudentAge
		OR dbo.CalcAge (Cast(BAFFDE.DateOfBirth as datetime), getdate()) < Age.NonStudentAge  
	OR BAFFDE.DependentRelationID IN (2, 43, 44))'  -- set to null for all spouses regardless of age.
	*/
/***************************************************************************************

	Richard W Collins		06/06/2005		TD #4133
	
 	Removed from above since DATEDIFF for years only would not work in some cases
	
 AND 	((DATEDIFF(YY,BAFFDE.DateOfBirth,GETDATE()) >= Age.StudentAge
		OR DATEDIFF(YY,BAFFDE.DateOfBirth,GETDATE()) < Age.NonStudentAge)
		

		
		
		
***************************************************************************************/

	
/*	
	
-- Replace the Place-holders in the SQL string
set @sql = REPLACE(@sql, '@FromClause', @FromClause)
set @sql = REPLACE(@sql, '@WhereClause', @WhereClause)
set @sql = REPLACE(@sql, '@intJobsID', @intJobsID)


EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varWhereClause1', @varWhereClause1 OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varWhereClause2', @varWhereClause2 OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varFromClause1', @varFromClause1 OUTPUT
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, '@varFromClause2', @varFromClause2 OUTPUT

set @sql = REPLACE(@sql, '@varWhereClause1', ISNULL(@varWhereClause1, ''))
set @sql = REPLACE(@sql, '@varWhereClause2', ISNULL(@varWhereClause2, ''))
set @sql = REPLACE(@sql, '@varFromClause1', ISNULL(@varFromClause1, ''))
set @sql = REPLACE(@sql, '@varFromClause2', ISNULL(@varFromClause2, ''))


EXEC(@sql)

SET @varLogMsg = 'INS09 (Student Status Code) for Products with Student Age Rules End'	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
*/

-- End TD #2891 Removal

----------------------------------------------------------

--  Mark Records as DO NOT SEND For PER, N3, and N4 if the Dependent's
--  Address is the same as the Subscriber.
--  (This can be overridden by a registry key of 'AlwaysSendDepAddress'=1.)

SET @varLogMsg = 'AlwaysSendDepAddress Registry Key Lookup'	

DECLARE @SendDepAddress int
EXEC	sp_mapGetDBRegValue @intEmployersID, 
				@intJobsID, 
				'AlwaysSendDepAddress',  	
				@SendDepAddress OUTPUT
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1				
	
IF IsNull(@SendDepAddress, 0) <> 1
BEGIN
-- PER
	SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - PER'	
	
	UPDATE PER
	SET IncludeInFile = 199
	FROM DataOutSingleBAFFDependents BAFFDE 
	JOIN dataout834PER PER ON PER.MapperID = BAFFDE.MapperID
				AND PER.mapJobsID = BAFFDE.mapJobsID
	WHERE BAFFDE.mapJobsID = @intJobsID
	AND BAFFDE.SameAddressAsEmployee = 1
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1				
-- N3
	SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - N3'	
	
	UPDATE N3
	SET IncludeInFile = 199
	FROM DataOutSingleBAFFDependents BAFFDE 
	JOIN dataout834N3 N3 ON N3.MapperID = BAFFDE.MapperID
				AND N3.mapJobsID = BAFFDE.mapJobsID
	WHERE BAFFDE.mapJobsID = @intJobsID
	AND BAFFDE.SameAddressAsEmployee = 1
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1				
		
-- N4
	SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - N4'
	
	UPDATE N4
	SET IncludeInFile = 199
	FROM DataOutSingleBAFFDependents BAFFDE 
	JOIN dataout834N4 N4 on N4.MapperID = BAFFDE.MapperID
				and N4.mapJobsID = BAFFDE.mapJobsID
	WHERE BAFFDE.mapJobsID = @intJobsID
	AND BAFFDE.SameAddressAsEmployee = 1
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1				
		
	/*

	 Richard W Collins  -  7/8/2004
	 Show PER Record where theres a difference in the dependents Home Phone, Work Phone
	 or email addresses

	*/
	
	SET @varLogMsg = 'AlwaysSendDepAddress Registry Key - Show PER Record where theres a difference in the dependents Home Phone, Work Phone or email'

	Update DataOut834PER
	Set IncludeInFile = 1
	From
	  DataOut834PER DOP
	  Inner Join   
		DataOutSingleBAFFEmployees E on DOP.SubscriberMapperID = E.MapperID
	  Inner Join  
		DataOutSingleBAFFDependents D on DOP.DependentsMapperID = D.MapperID
	Where 
	(
	-- Home Phone
	 ( IsNull(E.HomePhone,'') <> IsNull(D.HomePhone, E.HomePhone)
	   AND D.SameAddressAsEmployee = 1
	   AND
	   (DOP.PER03_Comm_Number_Qual = 'HP' Or
		DOP.PER05_Comm_Number_Qual = 'HP' Or
		DOP.PER07_Comm_Number_Qual = 'HP')
	 ) 
	-- Work Phone
	  Or
	 ( IsNull(E.WorkPhone,'') <> IsNull(D.WorkPhone, E.WorkPhone)
	   AND D.SameAddressAsEmployee = 1
	   AND
	   (DOP.PER03_Comm_Number_Qual = 'WP' Or
		DOP.PER05_Comm_Number_Qual = 'WP' Or
		DOP.PER07_Comm_Number_Qual = 'WP')
	 )  

	-- Email address
	  Or
	 ( IsNull(E.Email,'') <> IsNull(D.EMail, E.EMail)
	   AND D.SameAddressAsEmployee = 1
	   And
	   (DOP.PER03_Comm_Number_Qual = 'EM' Or
		DOP.PER05_Comm_Number_Qual = 'EM' Or
		DOP.PER07_Comm_Number_Qual = 'EM')
	 )  


	)
	And DOP.IncludeInFile = 199
	And DOP.IsSubscriber <> 1
	And DOP.mapJobsID = @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

/*

 End Richard W Collins Mod  -  7/8/2004

*/
   
 
END


/*

	Richard W Collins		8/23/2004
	Update INS02 element to 18 for all subscribers having INS02 <> 18
	TD #1211

*/
SET @varLogMsg = 'Update INS02 to 18 for all subscribers having INS02 <> 18'

UPDATE 	DataOut834INS
SET	INS02_Individual_Relat_Code = '18'
WHERE	INS02_Individual_Relat_Code <> '18'
AND	INS01_Yes_No_Cond_Resp_Code = 'Y'
AND	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

/*

 	End Richard W Collins Mod	08/23/2004

*/

----------------------------------------------------------

/* njohnson on 5/21/2004
	Added logic to set DTP 303, 348, or 349 to the greater of the existing date
	and the date in the registry key, if the key exists.  NOTE: does not filter 
	on mapSegmentID, so it will update every record where 
	(Used by keys DTP303MinDate, DTP348MinDate, and DTP349MinDate)

*/
DECLARE @DTPMinDate VARCHAR(20)

-- DTP*348
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP348MinDate', @DTPMinDate OUTPUT
IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	SET @varLogMsg = 'DTP348MinDate = ' + @DTPMinDate
	
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '348'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
END


-- DTP*349
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP349MinDate', @DTPMinDate OUTPUT
IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	SET @varLogMsg = 'DTP349MinDate = ' + @DTPMinDate
		
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '349'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
END

-- DTP*303
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DTP303MinDate', @DTPMinDate OUTPUT
IF ISDATE(ISNULL(@DTPMinDate, '')) = 1
BEGIN
	SET @varLogMsg = 'DTP303MinDate = ' + @DTPMinDate
	
	UPDATE  DO
	SET	DTP03_Date_Time_Period = CONVERT(VARCHAR, 
						 (dbo.mapMaxDate(CAST(@DTPMinDate AS DATETIME), CAST(DTP03_Date_Time_Period AS DATETIME))), 
						 112)
	FROM DataOut834DTP DO
	WHERE mapJobsID = @intJobsID
	AND DTP03_Date_Time_Period IS NOT NULL
	AND DTP01_Date_Time_Qualifier = '303'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
END
----------------------------------------------------------

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END



/*	

	Richard W Collins	3/11/2005
	Update CountryCode to CA if the State is in Canada
	
*/
SET @varLogMsg = 'Update CountryCode to CA if the State is in Canada'

UPDATE	DataOut834N4
SET		N404_Country_Code = 'CA'
FROM	DataOut834N4
WHERE	mapJobsID = @intJobsID
AND		N402_State_Or_Prov_Code In
		('AB','BC','MB','NB','NL','NS','NT','NU','ON','PE','QC','SK','YT')
AND		mapDMTableID in (19,20)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
	
/*   
 Bobby Viall 05/11/2007
 TD #2289 - Send2100CUniqueAddress Job Registry Code  
 Code will send 2100C addresses that do not match 2100A addresses when  
 Send2100CUniqueAddress = 1  
 
 Bobby Viall 06/26/2007
 TD #2392 - Send 2100C Unique Addresses when no Nulls
 
 Bobby Viall 08/21/2007
 TD #2469 - Moved 2100C Unique Addresses code to precede zipcode reformatting (TD #3982)
 
 Bobby Viall 08/29/2007
 TD #2477 - Added logic to keep PAI addresses from being used if any part of them are null
*/  
  
SET @varLogMsg = 'Send2100CUniqueAddress Registry Key Lookup'

DECLARE @Send2100CUniqueAddress VARCHAR  
EXEC sp_mapGetDBRegValue @intEmployersID,   
    @intJobsID,   
    'Send2100CUniqueAddress',     
    @Send2100CUniqueAddress OUTPUT
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
  
SET @Send2100CUniqueAddress = IsNull(@Send2100CUniqueAddress, 0)
  
IF @Send2100CUniqueAddress = '1'  
BEGIN
	SET @varLogMsg = 'Exclude N3 segment if PersonsID does not exist in PersonAdditionalInfoCampus'
	
	UPDATE N
	SET N.IncludeInFile = 22
	FROM DataOut834N3 N
	LEFT JOIN PersonAdditionalInfoCampus PAI
		ON 	N.mapJobsID = PAI.mapJobsID
		AND	N.PersonsID = PAI.PersonsID
	WHERE N.mapJobsID = @intJobsID
		AND N.mapLoopID = 11
		AND N.mapSegmentID = 27
		AND PAI.PersonsID IS NULL
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
		
	SET @varLogMsg = 'Exclude N3 segment if both N3 addresses match both corresponding PersonAdditionalInfoCampus addresses'		
	
	UPDATE N
	SET N.IncludeInFile = 22
	FROM DataOut834N3 N
	INNER JOIN PersonAdditionalInfoCampus P
		ON N.mapEmployersID = P.mapEmployersID
		AND N.mapJobsID = P.mapJobsID
		AND N.PersonsID = P.PersonsID
	WHERE N.mapJobsID = @intJobsID
		AND N.mapLoopID = 11
		AND N.mapSegmentID = 27
		AND (
				(	ISNULL(N.N301_Address_Information,'') = ISNULL(P.MailingAddress,'')
				AND ISNULL(N.N302_Address_Information,'') = ISNULL(P.MailingAddress1,'')
				)
			OR 	(	P.MailingAddress IS NULL
				)
			)
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
	SET @varLogMsg = 'Include N3 segment if no N3 addresses match their corresponding PersonAdditionalInfoCampus addresses'
	
	UPDATE N
	SET N.N301_Address_Information = P.MailingAddress, 
		N.N302_Address_Information = P.MailingAddress1
	FROM DataOut834N3 N
	INNER JOIN PersonAdditionalInfoCampus P
		ON N.mapEmployersID = P.mapEmployersID
		AND N.mapJobsID = P.mapJobsID
		AND N.PersonsID = P.PersonsID
	WHERE N.mapJobsID = @intJobsID
		AND N.mapLoopID = 11
		AND N.mapSegmentID = 27
		AND N.IncludeInFile = 1
		AND (ISNULL(N.N301_Address_Information,'') != ISNULL(P.MailingAddress,'')
			OR ISNULL(N.N302_Address_Information,'') != ISNULL(P.MailingAddress1,''))
		AND P.MailingAddress IS NOT NULL
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		
	SET @varLogMsg = 'Exclude N4 segment if PersonsID does not exist in PersonAdditionalInfoCampus'
	
	UPDATE N
	SET N.IncludeInFile = 22
	FROM DataOut834N4 N
	LEFT JOIN PersonAdditionalInfoCampus PAI
		ON 	N.mapJobsID = PAI.mapJobsID
		AND	N.PersonsID = PAI.PersonsID
	WHERE N.mapJobsID = @intJobsID
		AND N.mapLoopID = 11
		AND N.mapSegmentID = 28
		AND PAI.PersonsID IS NULL
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
	
	SET @varLogMsg = 'Exclude N4 segment if all N4 addresses match all corresponding PersonAdditionalInfoCampus addresses'
	
	UPDATE N
	SET N.IncludeInFile = 22
	FROM DataOut834N4 N
	INNER JOIN PersonAdditionalInfoCampus P
		ON N.mapEmployersID = P.mapEmployersID
		AND N.mapJobsID = P.mapJobsID
		AND N.PersonsID = P.PersonsID
	WHERE N.mapJobsID = @intJobsID
		AND N.mapLoopID = 11
		AND N.mapSegmentID = 28
		AND (
				(	ISNULL(N.N401_City_Name,'') = ISNULL(P.MailingCity,'')
				AND ISNULL(N.N402_State_Or_Prov_Code,'') = ISNULL(P.MailingState,'')
				AND ISNULL(N.N403_Postal_Code,'') = ISNULL(P.MailingZip,'')
				)
			OR (	P.MailingCity IS NULL
				OR P.MailingState IS NULL
				OR P.MailingZip IS NULL
				)
			)
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1		
		
	
	SET @varLogMsg = 'Include N4 segment if no N4 addresses match their corresponding PersonAdditionalInfoCampus addresses'
	
	UPDATE N
	SET N.N401_City_Name = P.MailingCity, 
		N.N402_State_Or_Prov_Code = P.MailingState, 
		N.N403_Postal_Code = P.MailingZip
	FROM DataOut834N4 N
	INNER JOIN PersonAdditionalInfoCampus P
		ON N.mapEmployersID = P.mapEmployersID
		AND N.mapJobsID = P.mapJobsID
		AND N.PersonsID = P.PersonsID
	WHERE N.mapJobsID = @intJobsID
		AND N.mapLoopID = 11
		AND N.mapSegmentID = 28
		AND N.IncludeInFile = 1
		AND (ISNULL(N.N401_City_Name,'') != ISNULL(P.MailingCity,'')
			OR ISNULL(N.N402_State_Or_Prov_Code,'') != ISNULL(P.MailingState,'')
			OR ISNULL(N.N403_Postal_Code,'') != ISNULL(P.MailingZip,''))
		AND P.MailingCity IS NOT NULL
		AND P.MailingState IS NOT NULL
		AND P.MailingZip IS NOT NULL
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
	SET @varLogMsg = 'Include N3 segment if N4 segment is included'
	
	UPDATE N3
	SET N3.IncludeInFile = 1
	FROM DataOut834N3 N3
	INNER JOIN DataOut834N4 N4
		ON N3.mapEmployersID = N4.mapEmployersID
		AND N3.mapJobsID = N4.mapJobsID
		AND N3.PersonsID = N4.PersonsID
		AND N3.mapLoopID = N4.mapLoopID
	WHERE N3.mapJobsID = @intJobsID
		AND N3.mapLoopID = 11
		AND N3.mapSegmentID = 27
		AND N4.mapSegmentID = 28
		AND N3.IncludeInFile = 22
		AND N4.IncludeInFile = 1
		AND N3.N301_Address_Information IS NOT NULL
		AND N4.N401_City_Name IS NOT NULL
		AND N4.N402_State_Or_Prov_Code IS NOT NULL
		AND N4.N403_Postal_Code IS NOT NULL
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
	SET @varLogMsg = 'Include N4 segment if N3 segment is included'
	
	UPDATE N4
	SET N4.IncludeInFile = 1
	FROM DataOut834N4 N4
	INNER JOIN DataOut834N3 N3
		ON N4.mapEmployersID = N3.mapEmployersID
		AND N4.mapJobsID = N3.mapJobsID
		AND N4.PersonsID = N3.PersonsID
		AND N3.mapLoopID = N4.mapLoopID
	WHERE N4.mapJobsID = @intJobsID
		AND N4.mapLoopID = 11
		AND N4.mapSegmentID = 28
		AND N3.mapSegmentID = 27
		AND N4.IncludeInFile = 22
		AND N3.IncludeInFile = 1
		AND N3.N301_Address_Information IS NOT NULL
		AND N4.N401_City_Name IS NOT NULL
		AND N4.N402_State_Or_Prov_Code IS NOT NULL
		AND N4.N403_Postal_Code IS NOT NULL
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
	
	SET @varLogMsg = 'Exclude NM1 segment if N3 and N4 segments are excluded'
	
	UPDATE NM1
	SET NM1.IncludeInFile = 22
	FROM DataOut834NM1 NM1
	INNER JOIN DataOut834N3 N3
		ON NM1.mapEmployersID = N3.mapEmployersID
		AND NM1.mapJobsID = N3.mapJobsID
		AND NM1.PersonsID = N3.PersonsID
		AND NM1.mapLoopID = N3.mapLoopID
	INNER JOIN DataOut834N4 N4
		ON NM1.mapEmployersID = N4.mapEmployersID
		AND NM1.mapJobsID = N4.mapJobsID
		AND NM1.PersonsID = N4.PersonsID
		AND NM1.mapLoopID = N4.mapLoopID
	WHERE NM1.mapJobsID = @intJobsID
		AND NM1.mapLoopID = 11
		AND NM1.mapSegmentID = 26
		AND N3.mapSegmentID = 27
		AND N4.mapSegmentID = 28
		AND NM1.IncludeInFile = 1
		AND N3.IncludeInFile != 1
		AND N4.IncludeInFile != 1
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
		
		
	SET @varLogMsg = 'Include NM1 segment if N3 or N4 segment is included'		

	UPDATE NM1
	SET NM1.IncludeInFile = 1
	FROM DataOut834NM1 NM1
	INNER JOIN DataOut834N3 N3
		ON NM1.mapEmployersID = N3.mapEmployersID
		AND NM1.mapJobsID = N3.mapJobsID
		AND NM1.PersonsID = N3.PersonsID
		AND NM1.mapLoopID = N3.mapLoopID
	INNER JOIN DataOut834N4 N4
		ON NM1.mapEmployersID = N4.mapEmployersID
		AND NM1.mapJobsID = N4.mapJobsID
		AND NM1.PersonsID = N4.PersonsID
		AND NM1.mapLoopID = N4.mapLoopID
	WHERE NM1.mapJobsID = @intJobsID
		AND NM1.mapLoopID = 11
		AND NM1.mapSegmentID = 26
		AND N3.mapSegmentID = 27
		AND N4.mapSegmentID = 28
		AND N3.IncludeInFile = 1
		AND N4.IncludeInFile = 1
		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
END  
    
/* End Send2100CUniqueAddress Code   */ 	
	
		
/*

	Richard W Collins	3/18/2005
	Update ZipCode to remove hyphen, blanks or puntuation
	
*/

SET @varLogMsg = 'Update ZipCode -- Remove spaces'

EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code',' ',''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	

SET @varLogMsg = 'Update ZipCode -- Remove Hyphens'	

EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','-',''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


SET @varLogMsg = 'Update ZipCode -- Remove Puntuation'	
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','!',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','.',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','?',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','*',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','&',''
EXEC 	sp_br_ReplaceField	 @intEmployersID, @intJobsID,'DataOut834N4','N403_Postal_Code','@',''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
/*	
	Richard W Collins	4/04/2005
	Trim Country Code to 3 characters per TD #3690
	
*/
SET @varLogMsg = 'Trim Country Code to 3 characters per TD #3690'	

UPDATE	DataOut834N4
SET		N404_Country_Code = Left(N404_Country_Code,3)
FROM	DataOut834N4
WHERE	mapJobsID = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
/*	
	Richard W Collins	7/05/2005
	TD #3982
	
*/

-- Blank State if Country Code is not CAN, USA or BLANK
SET @varLogMsg = 'Blank State if Country Code is not CAN, USA or BLANK'	

UPDATE	DO
SET		N402_State_Or_Prov_Code = NULL
FROM	DataOut834N4 DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[N404_Country_Code],'USA') Not In ('US','USA','U.S','CAN','CA')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
	
-- Blank Email if invalid
SET @varLogMsg = 'Clear Email if invalid PER04'

UPDATE 	DO
SET 	DO.[PER04_Comm_Number] = NULL
FROM	DataOut834PER DO
WHERE 	[mapJobsID]	=	@intJobsID
AND		DO.[PER03_Comm_Number_Qual] = 'EM'
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER04_Comm_Number]))) = 0 											
		AND 	LEFT(LTRIM(DO.[PER04_Comm_Number]), 1) <> '@'  													
		AND 	RIGHT(RTRIM(DO.[PER04_Comm_Number]), 1) <> '.' 														
		AND 	CHARINDEX('.',DO.[PER04_Comm_Number],CHARINDEX('@', DO.[PER04_Comm_Number])) - CHARINDEX('@', DO.[PER04_Comm_Number]) > 1 		
		AND 	LEN(LTRIM(RTRIM(DO.[PER04_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER04_Comm_Number])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER04_Comm_Number])))) >= 3 									
		AND 	(CHARINDEX('.@', DO.[PER04_Comm_Number]) = 0 AND CHARINDEX('..', DO.[PER04_Comm_Number]) = 0) 					
		)
AND		ISNULL(DO.[PER04_Comm_Number],'') != ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1


SET @varLogMsg = 'Clear Email if invalid PER06'

UPDATE 	DO
SET 	DO.[PER06_Comm_Number] = NULL
FROM	DataOut834PER DO
WHERE 	[mapJobsID]	=	@intJobsID
AND		DO.[PER05_Comm_Number_Qual] = 'EM'
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER06_Comm_Number]))) = 0 											
		AND 	LEFT(LTRIM(DO.[PER06_Comm_Number]), 1) <> '@'  														
		AND 	RIGHT(RTRIM(DO.[PER06_Comm_Number]), 1) <> '.' 														
		AND 	CHARINDEX('.',DO.[PER06_Comm_Number],CHARINDEX('@', DO.[PER06_Comm_Number])) - CHARINDEX('@', DO.[PER06_Comm_Number]) > 1 		
		AND 	LEN(LTRIM(RTRIM(DO.[PER06_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER06_Comm_Number])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER06_Comm_Number])))) >= 3 									
		AND 	(CHARINDEX('.@', DO.[PER06_Comm_Number]) = 0 AND CHARINDEX('..', DO.[PER06_Comm_Number]) = 0) 					
		)
AND		ISNULL(DO.[PER06_Comm_Number],'') != ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1
	
SET @varLogMsg = 'Clear Email if invalid PER08'

UPDATE 	DO
SET 	DO.[PER08_Comm_Number] = NULL
FROM	DataOut834PER DO
WHERE 	[mapJobsID]	=	@intJobsID
AND		DO.[PER07_Comm_Number_Qual] = 'EM'
AND 	NOT
		(
				CHARINDEX(CHAR(32), LTRIM(RTRIM(DO.[PER08_Comm_Number]))) = 0 											
		AND 	LEFT(LTRIM(DO.[PER08_Comm_Number]), 1) <> '@'  														
		AND 	RIGHT(RTRIM(DO.[PER08_Comm_Number]), 1) <> '.' 														
		AND 	CHARINDEX('.',DO.[PER08_Comm_Number],CHARINDEX('@', DO.[PER08_Comm_Number])) - CHARINDEX('@', DO.[PER08_Comm_Number]) > 1 		
		AND 	LEN(LTRIM(RTRIM(DO.[PER08_Comm_Number]))) - LEN(REPLACE(LTRIM(RTRIM(DO.[PER08_Comm_Number])), '@', '')) = 1 		
		AND 	CHARINDEX('.', REVERSE(LTRIM(RTRIM(DO.[PER08_Comm_Number])))) >= 3 									
		AND 	(CHARINDEX('.@', DO.[PER08_Comm_Number]) = 0 AND CHARINDEX('..', DO.[PER08_Comm_Number]) = 0) 					
		)
AND		ISNULL(DO.[PER08_Comm_Number],'') != ''
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1	
		

SET @varLogMsg = 'Postal code should be no longer than 9 characters '

UPDATE	DO
SET		DO.[N403_Postal_Code] = Left(DO.[N403_Postal_Code],9)
FROM	DataOut834N4 DO
WHERE	DO.[mapJobsID] = @intJobsID		
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

-- INS08 should be NULL when INS01 != 'Y'
/*
UPDATE	DO
SET		DO.[INS08_Employment_Status_Code] = NULL
FROM	DataOut834INS DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(DO.[INS01_Yes_No_Cond_Resp_Code],'') != 'Y'
*/

-- HD05 should be NULL when INS01 != 'Y'

SET @varLogMsg = 'HD05 should be NULL when INS01 != Y'

UPDATE	HD
SET		HD.[HD05_Coverage_Level_Code] = NULL
FROM	DataOut834HD	HD
JOIN	DataOut834INS	INS 	On	INS.[mapJobsID] = 	HD.[mapJobsID]
								And	INS.[MapperID]	=	HD.[MapperID]
WHERE	HD.[mapJobsID] = @intJobsID
AND		ISNULL(INS.[INS01_Yes_No_Cond_Resp_Code],'') != 'Y'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1



IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
