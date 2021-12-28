CREATE PROCEDURE [Stage].[sp_JobLogic_Ptek_P01_Demographic_Load]	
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
Purpose :	This Proc will perform standard Inbound Interface logic for BAFF Demo files to Campus

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Thuy Bui		07/19/2006

History:	
			Thuy Bui		04/19/2005		Added call to sp_update_MapperData instead of inside BASyncData50.DLL
			
			Thuy Bui		11/17/2005		The new sp_update_MapperData is no longer execute sp_get_BAFF_Standard_Tables. I've validated that this new deployment on 11/14/2005 is only affected Ptek. The file was loaded on DEV w/o any problem. I'm requesting the DBA to push sp_Interface_PTEK_Demo_Load forward to ACCPT to test.
			
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 1
	SET 	@intJobsID 			= 17
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec [sp_JobLogic_Ptek_P01_Demographic_Load]	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
												@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 1
	SET 	@intJobsID 			= 17
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_P01_Demographic_Load'


/*************************************************************************
Delete Data From BAFFIn Tables
*************************************************************************/
EXEC sp_delete_Inbound_Working_Tables 	@intEmployersID, @intJobsID


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
EXEC sp_DATAIN_PTEK_P01_Payroll		@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
Copy Data From BAFFIn Tables To Error Tables
*************************************************************************/
EXEC sp_copy_BAFFIn40_Tables 		@intEmployersID, @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


-- Phone field format
EXEC sp_br_FormatPhoneField 		@intEmployersID, @intJobsId, 'BAFFInEmployees',	'WorkPhone'


-- Put nulls in OrgDate3 field if it is blanks
UPDATE	BAFFInEmployees
SET		OrgDate3 = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(OrgDate3))) = 0

-- Put nulls in TerminationDate field if it is blanks
UPDATE	BAFFInEmployees
SET		TerminationDate = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(TerminationDate))) = 0

-- Put nulls in HomePhone field if it is blanks
UPDATE	BAFFInEmployees
SET		HomePhone = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(HomePhone))) = 0

-- Put nulls in WorkPhone field if it is blanks
UPDATE	BAFFInEmployees
SET		WorkPhone = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(WorkPhone))) = 0

-- Put nulls in CellularPhone field if it is blanks
UPDATE	BAFFInEmployees
SET		CellularPhone = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(CellularPhone))) = 0

-- Put nulls in Fax field if it is blanks
UPDATE	BAFFInEmployees
SET		Fax = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		LEN(LTRIM(RTRIM(Fax))) = 0

-- Put AdjustedHireDate into HireDate if AdjustedHireDate is not null and > HireDate
UPDATE	BAFFInEmployees
SET		HireDate = AdjustedHireDate
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		AdjustedHireDate IS NOT Null
AND		CAST(AdjustedHireDate AS datetime) > CAST(HireDate AS datetime) 

-- Update TerminationDate = Null where AdjustedHireDate or HireDate > TerminationDate
UPDATE	BAFFInEmployees
SET		TerminationDate = Null
WHERE	mapEmployersID = @intEmployersID	
AND		mapJobsID = @intJobsID
AND		TerminationDate IS Null
AND		(
		CAST(AdjustedHireDate AS datetime) > CAST(TerminationDate AS datetime) 
		OR CAST(HireDate AS datetime) > CAST(TerminationDate AS datetime) 
		)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
		Default new hire ClassDate to HireDate
*************************************************************************/
SET @varLogMsg = 'New hire ClassDate to HireDate Logic'

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DefaultNHClassDateToHireDate', @vcDefaultNHClassDateToHireDate OUTPUT

IF 	ISNULL(@vcDefaultNHClassDateToHireDate, '0') = '1'
	BEGIN
		--	New Hire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				LEFT JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
		WHERE	E.[mapJobsID] = @intJobsID
		AND		P.[SSN] IS Null
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 11
				GOTO 	ERRORHANDLER
			END

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate', 1

		-- 	Rehire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	!=	14
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
		
		IF @@ERROR != 0 
			BEGIN
				SET		@intError = 12
				GOTO 	ERRORHANDLER
			END

			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default rehire ClassDate to HireDate', 1
			
	END
	


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	

/*************************************************************************
EDIT CHECKS
*************************************************************************/
SET @varLogMsg = 'Edit Check BAFF'

EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rule Edit checks'


SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Clear DataOrphanRecord Table',1	

EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg	


/*************************************************************************
UPDATE ERROR TABLE NAME
*************************************************************************/
--Update ErrorTableName
UPDATE 	mapErrorReport
SET 	[FileName] = CONVERT(varchar, GetDate(), 112)
WHERE 	mapJobsID = @intJobsID
	

/*************************************************************************
UPDATE LOAD LOG ID
*************************************************************************/
UPDATE 	mapFileLoadLog 
SET 	CompletedDateTime = GetDate(), 
		LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
	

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
