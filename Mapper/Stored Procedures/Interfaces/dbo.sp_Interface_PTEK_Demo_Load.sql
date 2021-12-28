CREATE PROCEDURE stage.sp_Interface_PTEK_Demo_Load	(@intEmployersID 	as int,
														@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		08/23/2002

History:	Hung Bui		08/23/2002		Created		

			Thuy Bui		04/19/2005		Added call to sp_update_MapperData instead of inside BASyncData50.DLL
			
			Thuy Bui		11/17/2005		The new sp_update_MapperData is no longer execute sp_get_BAFF_Standard_Tables. I've validated that this new deployment on 11/14/2005 is only affected Ptek. The file was loaded on DEV w/o any problem. I'm requesting the DBA to push sp_Interface_PTEK_Demo_Load forward to ACCPT to test.
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @intLogLoadID			int
DECLARE @intCampusEmployersID	int
DECLARE @intTestMode			int
DECLARE @intNextYearMode		int
DECLARE @intTrackChanges		int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)
DECLARE	@varStaticErrorFileName	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @dtFileDateTime 		smalldatetime

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	1		
	SET @intJobsID = 		17	
*/

SET NOCOUNT ON

/*************************************************************************
Delete Data From BAFFIn Tables
*************************************************************************/
EXEC sp_delete_Inbound_Working_Tables 	@intEmployersID, @intJobsID


/*************************************************************************
TEST MODE - Next Year Mode
See if we are supposed to be running in Test Mode -
	TestMode = 1 		- Do not update Campus in Test Mode
	NextYearMode = 1 	- Pull from Next Year Tables
	TrackChanges = 1 	- Perform Change Detection
*************************************************************************/
--Set the Defaults for these Vars
exec sp_get_Job_Prefs	@intEmployersID, 
						@intJobsID,
						@intTestMode 		OUTPUT,
						@intNextYearMode	OUTPUT,
						@intTrackChanges	OUTPUT
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 2
		GOTO 	ERRORHANDLER
	END


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
SET @dtFileDateTime = GETDATE()

EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, 'PTEK_P01_DATA.XLS', 2450000, @dtFileDateTime, NULL


/*************************************************************************
CLEAR MAP ERROR'S TABLE
Clear the mapErrors Table with the same JobsID
*************************************************************************/
DELETE 	mapErrors
WHERE 	mapJobsID = @intJobsID


/*************************************************************************
LINKED SERVER
Get the Linked Server Info and Link the Server
Get the Prefix to append to the TableName in the rest of this sp
*************************************************************************/
exec sp_Util_AddLinkedServer_WithReturn @intEmployersID,
										@intJobsID,
										@varLSPrefix OUTPUT
	

/*************************************************************************
GET CAMPUS TABLES
*************************************************************************/
exec sp_get_BAFF_CampusConfigTables	@intEmployersID, 
									@intJobsID,
									@varLSPrefix,
									@intCampusEmployersID OUTPUT

	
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
EXEC sp_conversion_BAFF				@intEmployersID, @intJobsID, @intLogLoadID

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


/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


/*************************************************************************
BUSINESS RULES
*************************************************************************/


/*************************************************************************
POPULATE MAPPER TABLES
*************************************************************************/
exec sp_populate_Persons 					@intEmployersID, @intJobsID
exec sp_populate_PersonCoverage				@intEmployersID, @intJobsID
exec sp_populate_PendingPersonCoverage		@intEmployersID, @intJobsID
exec sp_populate_Dependents 				@intEmployersID, @intJobsID
exec sp_populate_DependentCoverage 			@intEmployersID, @intJobsID
exec sp_populate_BeneficiaryPercentage		@intEmployersID, @intJobsID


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
	--Get the SP name
	SELECT	@varSPName = object_name(@@procid)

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
