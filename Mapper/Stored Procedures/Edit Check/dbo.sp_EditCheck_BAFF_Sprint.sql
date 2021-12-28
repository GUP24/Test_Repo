create procedure stage.sp_EditCheck_BAFF_Sprint	(	@intEmployersID AS int,
														@intJobsID 		AS int)

AS

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/18/2003
** AUTHOR: 					Hung Bui
** PURPOSE: 				To run all standard edit checks for a client
**
** MODIFICATION HISTORY:	06/18/2003		HTB		CREATED
*/

set nocount on

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)

/*
DECLARE	@dtStartDate			datetime
DECLARE	@varSPName				varchar(100)
DECLARE	@varProcessBlock		varchar(255)

SELECT @varSPName = OBJECT_NAME(@@PROCID)


*/

-------------------------------------------------------------------
-- 'BAFFInEmployees'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployees'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FOR 
	SELECT	DISTINCT
			a.FieldName, 
			d.mapRulesID
	FROM	mapFieldFormats a
		inner join mapTables b
			on b.TableName = @vcTableName
				AND		a.mapTablesID = b.mapTablesID
		inner join mapFieldRules d
			on d.mapJobsID IN (-1, @intJobsID)
				AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName

		-- Numeric Check
		IF @iRuleID = 3
			EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName

		-- Date Check
		IF @iRuleID = 4
			EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName

		-- Code Check
		IF @iRuleID = 5
			EXEC sp_ec_codecheck 			@intEmployersID, @intJobsID, @vcTableName, @vcFieldName

		FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID
	END

-- Close Cursor --
CLOSE  mapFieldFormats_Cursor
DEALLOCATE mapFieldFormats_Cursor

EXEC sp_ec_codecheck_EmployersLocationName	@intEmployersID, @intJobsID, @vcTableName, 'EmployersLocationName'
EXEC sp_ec_codecheck_ClassID 				@intEmployersID, @intJobsID, @vcTableName, 'ClassID'
EXEC sp_ec_codecheck_PersonStatusID			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_ec_codecheck_PayCycleID				@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'
EXEC sp_ec_codecheck_GenderID				@intEmployersID, @intJobsID, @vcTableName, 'GenderID'
EXEC sp_ec_codecheck_MaritalStatusID		@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'
EXEC sp_ec_codecheck_OrgFields 				@intEmployersID, @intJobsID, 1, 9, @vcTableName

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_state 							@intEmployersID, @intJobsID, @vcTableName, 'State'
EXEC sp_ec_zip		 						@intJobsID, @vcTableName, 'Zip'
EXEC sp_ec_email 							@intJobsID, @vcTableName, 'Email'

EXEC sp_ec_terminationdate 					@intJobsID, @vcTableName, 'TerminationDate'
-- EXEC sp_ec_rehiredate 						@intJobsID, @vcTableName, 'AdjustedHireDate'
EXEC sp_ec_retirementdate 					@intJobsID, @vcTableName, 'RetirementDate'
EXEC sp_ec_leaveofabsencedate 				@intJobsID, @vcTableName, 'LeaveOfAbsenceDate'
EXEC sp_ec_deathdate 						@intJobsID, @vcTableName, 'DeathDate'

-- phone check
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'WorkPhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'CellularPhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'Fax'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_DOB_HireDate			@intJobsID, @vcTableName, 'DateOfBirth', 		'HireDate'
EXEC sp_ec_IllogicalDateCondition_HireDate_ClassDate	@intJobsID, @vcTableName, 'HireDate', 			'ClassDate'
EXEC sp_ec_IllogicalDateCondition_HireDate_TermDate		@intJobsID, @vcTableName, 'HireDate', 			'TerminationDate'
EXEC sp_ec_IllogicalDateCondition_HireDate_RetireDate	@intJobsID, @vcTableName, 'HireDate', 			'RetirementDate'
EXEC sp_ec_IllogicalDateCondition_HireDate_LOADate		@intJobsID, @vcTableName, 'HireDate', 			'LeaveOfAbsenceDate'
EXEC sp_ec_IllogicalDateCondition_HireDate_DeathDate	@intJobsID, @vcTableName, 'HireDate', 			'DeathDate'
EXEC sp_ec_IllogicalDateCondition_LOADate_TermDate		@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'TerminationDate'
EXEC sp_ec_IllogicalDateCondition_LOADate_DeathDate		@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'DeathDate'
EXEC sp_ec_IllogicalDateCondition_LOADate_RetireDate 	@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'RetirementDate'
EXEC sp_ec_IllogicalDateCondition_LOADate_LOARetDate 	@intJobsID, @vcTableName, 'LeaveOfAbsenceDate', 'LeaveOfAbsenceReturnDate'
EXEC sp_ec_IllogicalDateCondition_RetireDate_DeathDate 	@intJobsID, @vcTableName, 'RetirementDate',	 	'DeathDate'

-- Status change
EXEC sp_br_status_changed_to_active 		@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_death 			@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_leaveofabsence @intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_retirement 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'
EXEC sp_br_status_changed_to_termination 	@intEmployersID, @intJobsID, @vcTableName, 'PersonStatusID'


END

go
dba.stagetodbo
go
