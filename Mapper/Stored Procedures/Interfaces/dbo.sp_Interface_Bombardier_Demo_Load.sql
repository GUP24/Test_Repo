/******** File 			-	sp_Interface_Bombardier_Demo_Load.sql		******** 
 ******** Created By   	- 	Hung Bui									******** 
 ******** Date 			- 	12/12/2002									********/
   
/***************************************************************   
****************************************************************
****************************************************************
MAKE SURE YOU REMOVE ALL THE $ IN THIS TEMPLATE
****************************************************************
****************************************************************
***************************************************************/

if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Interface_Bombardier_Demo_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Interface_Bombardier_Demo_Load]
GO

CREATE PROCEDURE [dbo].[sp_Interface_Bombardier_Demo_Load]	(	@intEmployersID 	as int,
																@intJobsID 			as int)

AS

/******************************************************************
Purpose :   This store procedure is use to load a non standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Hung Bui		12/12/2002

History:	Hung Bui		12/12/2002		Created		

			R.Collins		08/24/2005		Removed TRUNC. and replaced with Delete from
*******************************************************************/

DECLARE @intLogLoadID			int

DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

DECLARE @dtFileDateTime 		smalldatetime

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID = 	28	
	SET @intJobsID = 		324
	
	EXEC dbo.sp_Interface_Bombardier_Demo_Load @intEmployersID, @intJobsID
*/

SET NOCOUNT ON

/*************************************************************************
Delete Data From BAFFIn Tables
*************************************************************************/
-- EXEC dbo.sp_delete_Inbound_Working_Tables 	@intEmployersID, @intJobsID


/*************************************************************************
LOG LOAD ID
Get the Next LogLoad ID
*************************************************************************/
--Get the Next LogLoad ID
SET @dtFileDateTime = GETDATE()

EXEC @intLogLoadID = sp_LogLoad_NoSelect @intEmployersID, @intJobsID, 'Bombardier_H01_DATA.XLS', 2450000, @dtFileDateTime, NULL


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
															@intEmployerPersonStatus	= 1,
															@intEmployersLocationOption	= 1,
															@intEmployerDependentRelation = 1

	
/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information from CLIENT SPECIFIC TABLES to BAFF TABLES
*************************************************************************/
EXEC sp_DATAIN_Bombardier_H01_Demo	@intEmployersID, @intJobsID, @intLogLoadID


/*************************************************************************
Copy Data From BAFFIn Tables To Error Tables
*************************************************************************/
EXEC sp_copy_BAFFIn40_Tables 		@intEmployersID, @intJobsID


DELETE FROM ArchiveBAFFInEmployees

INSERT	INTO ArchiveBAFFInEmployees
SELECT	*
FROM	BAFFInEmployees
WHERE	mapJobsID = @intJobsID


/*************************************************************************
CONVERSION
*************************************************************************/
-- ClassDate
UPDATE	E
SET		ClassDate = CAST(@dtFileDateTime AS varchar)
FROM	BAFFInEmployees AS E
WHERE	mapJobsID = @intJobsID
AND		ClassDate IS NULL

-- AddressChangeDate
UPDATE	E
SET		AddressChangeDate = CAST(@dtFileDateTime AS varchar)
FROM	BAFFInEmployees AS E
WHERE	mapJobsID = @intJobsID
AND		AddressChangeDate IS NULL

-- LocationChangeDate
UPDATE	E
SET		LocationChangeDate = CAST(@dtFileDateTime AS varchar)
FROM	BAFFInEmployees AS E
WHERE	mapJobsID = @intJobsID
AND		LocationChangeDate IS NULL


EXEC sp_conversion_BAFF				@intEmployersID, @intJobsID, @intLogLoadID


-- Phone field format
EXEC sp_br_FormatPhoneField 		@intEmployersID, @intJobsId, 'BAFFInEmployees',	'HomePhone'


-- Default value for OrgDate1 is LocationChangeDate
-- If OrgField6ID changes, use FileDate/Date of change
UPDATE	E
SET		[OrgDate1] = E.[LocationChangeDate]
FROM	BAFFInEmployees AS E
WHERE	mapJobsID = @intJobsID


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
SET 	CompletedDateTime = GetDate(), LoadSuccess = 1
WHERE 	mapFileLoadLogID = @intLogLoadID	


/*************************************************************************
CLEAN UP MAPLOGCHANGES TABLE
*************************************************************************/
EXEC sp_del_mapLogChanges	@intEmployersID, @intJobsID


GO