CREATE PROCEDURE stage.sp_br_TCS_MasterFormatting
		(
				@intEmployersID as int,
				@intJobsID 		as int,
				@intLogLoadID	as int
				
		)

AS

/******************************************************************
Purpose :   This Proc will execute all formatting logic for ESO standard interfaces

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	04/06/2009

History:	

DECLARE @intEmployersID 	int
DECLARE @intJobsID			int
DECLARE @intLogLoadID 		int


SET @intEmployersID 		= 131
SET @intJobsID 				= 1303
SET @intLogLoadID			= -1


EXEC sp_br_TCS_MasterFormatting @intEmployersID, @intJobsID,  @intLogLoadID
*******************************************************************/


DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
DECLARE @varPreserveSSNDashes   varchar(200)
DECLARE @varTCSBypassFormatting varchar(200)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE @intLogLoadID 		int
	
	
	SET @intEmployersID 		= 131
	SET @intJobsID 				= 1303
	SET @intLogLoadID			= -1
	
*/

SET NOCOUNT ON



SET @varStoredProc = 'sp_br_TCS_MasterFormatting'

/**************************************************************************
Bypass Master Formatting Registry Key Value
***************************************************************************/
exec sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'TCS_Ignore_MasterFormatting', @varTCSBypassFormatting OUTPUT


IF 	ISNULL(@varTCSBypassFormatting,0) = 0
BEGIN

	-- Format Dates
	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutTCSDemo', 'DateofBirth',	101
	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutTCSDemo', 'HireDate',	101
	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutTCSDemo', 'DateofLastSalaryChange',	101
	EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutTCSCoverage', 'EffectiveDateofEmployeeCoverage',	101

	-- All UpperCase for Name fields
	EXEC sp_br_CharToUpper 	@intEmployersID, @intJobsID, 'DataOutTCSDemo' , 'EmployeeFirstName'
	EXEC sp_br_CharToUpper 	@intEmployersID, @intJobsID, 'DataOutTCSDemo' , 'EmployeeMiddleName'
	EXEC sp_br_CharToUpper 	@intEmployersID, @intJobsID, 'DataOutTCSDemo' , 'EmployeeLastName'
	
	-- Remove Dashes from EmployeeID (SSN) field
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSDemo', 'EmployeeID','-', ''
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSDemo', 'EmployeeTaxpayerID','-', ''
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSCoverage', 'EmployeeID','-', ''
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSDeduction', 'EmployeeID','-', ''
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSFMLA1', 'EmployeeID','-', ''
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSFMLA2', 'EmployeeID','-', ''
	
	-- Remove Decimals from Numeric fields
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSDemo', 'WeeklyScheduledWorkHours','.', ''
	EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutTCSCoverage', 'Earnings','.', ''	
END


	

SET NOCOUNT OFF



RETURN



SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 


--EXEC 

go
dba.stagetodbo
go
