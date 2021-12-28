CREATE PROCEDURE [STAGE].[sp_JobLogic_BAFF_Demo_Load_SDCC]	
	(
		@intEmployersID  	as int,   
		@intJobsID    		as int,  
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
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

Authors	:	Thuy Bui				09/15/2006

History:	Thuy Bui				09/15/2006	TD #1382
												Bernard, Tony <$kfab>, 9/15/2006:  
												Please update interface for OrgField9 data mapping per ISD version 2006.09. Thanks!
												
			Richard W Collins		02/05/2007	TD #2119
												Additional OrgField9 data mapping logic per ISD 2007.01		
												
			Anthony Bowman			01/20/2009	TD #3230
			                                    Addition OrgField9 data mapping logic										
				
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 92
	SET 	@intJobsID 			= 915
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_BAFF_Demo_Load_SDCC	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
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
	
	SET 	@intEmployersID 	= 92
	SET 	@intJobsID 			= 915
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/

SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_BAFF_Demo_Load_SDCC'


/******************************************************************
		Org field 9:  
		If Class Baff Code in (1,2,3,20,21,50,51) then personOrgValue.OrgField9ID = 8601
		If Class Baff Code in (5) then personOrgValue.OrgField9ID = 8602
		If Class Baff Code in (30,45) then personOrgValue.OrgField9ID = 8603
******************************************************************/
SET @varLogMsg = 'Org field 9 - Class Baff Code in (1,2,3,20,21,50,51)'


UPDATE	E
SET		[OrgField9ID]	= 	'1'
FROM	BAFFInEmployees AS E
--		INNER JOIN camEmployers AS CE			ON	CE.[EmployerKey]	=	CAST(E.[mapEmployersID] AS varchar)
--		INNER JOIN camClasses AS C				ON	C.[EmployersID]		=	CE.[EmployersID]
--												AND	C.[EmployerKey]		=	E.[ClassID]
--												AND	C.[EmployerKey]		IN	('1', '2', '3', '20', '21', '50', '51')
WHERE	E.[mapJobsID] = @intJobsID and E.[ClassID] IN('1', '2', '3', '20', '21', '50', '51')
--AND		E.[OrgField9ID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg

SET @varLogMsg = 'Org field 9 - Class Baff Code in (5)'


UPDATE	E
SET		[OrgField9ID]	= 	'2'
FROM	BAFFInEmployees AS E
--		INNER JOIN camEmployers AS CE			ON	CE.[EmployerKey]	=	CAST(E.[mapEmployersID] AS varchar)
--		INNER JOIN camClasses AS C				ON	C.[EmployersID]		=	CE.[EmployersID]
--												AND	C.[EmployerKey]		=	E.[ClassID]
--												AND	C.[EmployerKey]		IN	('5')
WHERE	E.[mapJobsID] = @intJobsID and E.[ClassID] IN('5')
--AND		E.[OrgField9ID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg

--TD #2119, added BAFF Classes 45
SET @varLogMsg = 'Org field 9 - Class Baff Code in (30,45)'


UPDATE	E
SET		[OrgField9ID]	= 	'99'
FROM	BAFFInEmployees AS E
--		INNER JOIN camEmployers AS CE			ON	CE.[EmployerKey]	=	CAST(E.[mapEmployersID] AS varchar)
--		INNER JOIN camClasses AS C				ON	C.[EmployersID]		=	CE.[EmployersID]
--												AND	C.[EmployerKey]		=	E.[ClassID]
--												AND	C.[EmployerKey]		IN	('30', '45')
WHERE	E.[mapJobsID] = @intJobsID and E.[ClassID] IN('30','45')
--AND		E.[OrgField9ID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg


/*
SET @varLogMsg = 'Org field 9 - All other Class Baff Code'


UPDATE	E
SET		[OrgField9ID]	= 	'99'
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		E.[OrgField9ID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 99
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'sp_Update_Mapper_Data_SDCC_H01', @varLogMsg
*/


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_codecheck_EmployersLocationname_Prior_Conversion BAFFInEmployees', 1, -1, @@ERROR
	
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_codecheck_EmployersLocationname_Prior_Conversion DataInBAFFPremiumPayment', 1, -1, @@ERROR

EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Default new hire ClassDate to HireDate
*************************************************************************/
SET @varLogMsg = 'Default New Hire Logic'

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
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - New Hire', 1, -1, @@ERROR
		
		
		-- 	Rehire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	!=	14
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
		
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - ReHire', 1, -1, @@ERROR
	END


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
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
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rule Edit checks'

SET @dteMaxDate = GETDATE()


EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_CoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ValidCoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ZeroCoverageLevelCheck', 1, -1, @@ERROR

-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID


EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_DP', 1, -1, @@ERROR

EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_EC', 1, -1, @@ERROR

EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_br_TaxFlag', 1, -1, @@ERROR


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


RETURN


ERRORHANDLER:
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID) 
	
	

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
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