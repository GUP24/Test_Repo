CREATE PROCEDURE stage.sp_Interface_Precept_DI_Demo_Load_45	(	@intEmployersID 	as int,
																	@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This Proc is use to load any client data onto Mapper's BAFF tables

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui			07/30/2002

History:	Hung Bui			07/30/2002		Created		

			Thuy Bui			04/19/2005		Added call to sp_update_MapperData instead of inside BASyncData50.DLL

			Thuy Bui			12/14/2005		Default new hire ClassDate to HireDate if mapJobsRegistry key DefaultNHClassDateToHireDate = 1
			
			Richard Collins		01/13/2006		TD #944 Added Rehire logic to registryKey DefaultNHClassDateToHireDate = 1 
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE @intTestMode			int
DECLARE @intCampusEmployersID	int
DECLARE @intNextYearMode		int

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)
DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE @dtFileDateTime 		smalldatetime


/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = $		
	SET @intJobsID = $	
*/

SET NOCOUNT ON

/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	Do not update Campus in Test Mode
	DO Not Update Changes Only Images
*************************************************************************/
SELECT 	@intTestMode = TestMode, 
		@intNextYearMode = NextYearMode
FROM 	mapJobsPrefs
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, NULL, NULL, NULL, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID

DELETE 	DataOrphanRecord
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkServer  	@intJobsID, DEFAULT, @varLSServerName OUTPUT, @varLSDatabaseName OUTPUT, @intLSCurrentDatabase OUTPUT, @intLSServerAddressesID OUTPUT

IF @intLSCurrentDatabase = 1
	SET @varLSPrefix = ''
ELSE	
	SET @varLSPrefix = '[' + @varLSServerName + '].[' + @varLSDatabaseName + '].[dbo].'
	

/*************************************************************************
GET CAMPUS TABLES

******* YOU NEED TO GET THE TRUE EMPLOYERID FROM CAMPUS TO BE USED WITH CONSOLIDATE **********

*************************************************************************/
EXEC sp_dt_Out_GetCampusConfigTables_EmployerKey_Truncate	@intEmployersID, 
															@intJobsID, 
															@varLSPrefix, 
															@intEmployers 				= 1,
															@intEmployersLocation		= 1,
															@intProducts				= 1,
															@intOptions					= 1,
															@intOrgFieldsValues			= 1,
															@intPayCycleAndCalendar		= 1,
															@intClassesOptions 			= 1,
															@intClasses 				= 1,
															@inteePersonStatus 			= 1,
															@intNegativesOptions 		= 1,
															@inteeCoverageLevels 		= 1,
															@intOptionsCoverageLevels 	= 1,
															@inteeEvents 				= 1,
															@inteeElectionType 			= 1,
															@inteeDependentRelation 	= 1,
															@inteeGender				= 1,
															@inteeMaritalStatus			= 1,
															@inteeSalutation			= 1,
															@inteeDependentStatus		= 1,
															@intEmployerPersonStatus	= 1

	
SELECT 	@intCampusEmployersID = EmployersID
FROM 	camEmployers
WHERE 	EmployerKey = CAST(@intEmployersID AS VARCHAR)


/*************************************************************************
GET BAFF STANDARD TABLES
Extract the BAFF Standard Tables From Campus
*************************************************************************/
EXEC sp_get_BAFF_Standard_Tables		@intEmployersID, 
										@intJobsID,
										@intLogLoadID,
										@varLSPrefix,
										@intNextYearMode,
										@intCampusEmployersID


/*************************************************************************
CONVERSION
*************************************************************************/
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'DataInBAFFPremiumPayment', 	'EmployersLocationName'


/*************************************************************************
CONVERSION
*************************************************************************/
UPDATE	BAFFInEmployees
SET		OrgField2ID = 'N - EE Prior Medical'
WHERE	mapJobsID = @intJobsID
AND		OrgField2ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField3ID = 'N - EE Maintain Other Medical'
WHERE	mapJobsID = @intJobsID
AND		OrgField3ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField4ID = 'N/A'
WHERE	mapJobsID = @intJobsID
AND		OrgField4ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField5ID = 'N/A'
WHERE	mapJobsID = @intJobsID
AND		OrgField5ID IS Null

UPDATE	BAFFInEmployees
SET		OrgField6ID = 'N'
WHERE	mapJobsID = @intJobsID
AND		OrgField6ID IS Null


EXEC sp_conversion_BAFF		@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
EDIT CHECKS
*************************************************************************/
-- Get BAFFInHeader.FileCreationDateTime for job
SELECT	@dtFileDateTime = CAST(LEFT(FileCreationDateTime, 10) AS smalldatetime)
FROM	BAFFInHeader
WHERE	mapJobsID = @intJobsID

-- HTB CODECHANGE 05/03/2002
UPDATE	e
SET		ClassDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		ClassDate IS NULL

-- MaritalStatusID
UPDATE	e
SET		MaritalStatusID = '0'
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		MaritalStatusID IS NULL

-- Salary2Value
UPDATE	e
SET		Salary2Value = Salary1Value
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		Salary2Value IS NULL

-- HTB CODECHANGE 20020510
UPDATE	e
SET		AddressChangeDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		AddressChangeDate IS NULL

UPDATE	e
SET		LocationChangeDate = @dtFileDateTime
FROM	BAFFInEmployees AS e
WHERE	mapJobsID = @intJobsID
AND		LocationChangeDate IS NULL


/*************************************************************************
		Default new hire ClassDate to HireDate
*************************************************************************/
EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DefaultNHClassDateToHireDate', @vcDefaultNHClassDateToHireDate OUTPUT

IF 	ISNULL(@vcDefaultNHClassDateToHireDate, '0') = '1'
	BEGIN
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				LEFT JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
		WHERE	E.[mapJobsID] = @intJobsID
		AND		P.[SSN] IS Null
		
		-- 	Rehire TD #944
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	!=	14
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
	END
	

EXEC sp_EditCheck_BAFF		@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID


EXEC sp_update_MapperData					@intEmployersID, @intJobsID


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


/*************************************************************************
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error getting mapJob Pref Information'
			WHEN 3 THEN 'Error getting the Log Log ID'
			WHEN 4 THEN 'Error Deleting the Error Table'
			WHEN 5 THEN 'Error getting the Linked Server Information'
			WHEN 6 THEN 'Error getting the Campus Config Table and Campus EmployersID'
			WHEN 7 THEN 'Error getting the BAFF 4.0 Standard Campus Tables'
			WHEN 8 THEN 'Error getting the DataOut BAFF 4.0 Standard data'
			WHEN 9 THEN 'Error performing the BAFF 4.0 Standard Conversions'
			WHEN 10 THEN 'Error performing the Track Changes'
			WHEN 11 THEN 'Error updating the Trailer Record'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
