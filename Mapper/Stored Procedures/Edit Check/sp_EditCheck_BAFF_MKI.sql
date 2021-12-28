create procedure [STAGE].[sp_EditCheck_BAFF_MKI]	(	
													@intEmployersID 	AS int,
													@intJobsID 			AS int,
													@intFileLoadLogID	AS int
													)

AS

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			06/04/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To run all standard edit checks for a client
**
** MODIFICATION HISTORY:	06/04/2002		HTB		CREATED
**							10/31/2002		HTB		MODIFIED
**													Remmed out EXEC sp_ec_Null_CoverageLevel_ProductType
**							09/15/2003		TNB		MODIFIED
**													Added edit check for NextYearSalaries.PayCycleID
**							04/28/2004		TNB		MODIFIED
**													Added edit check for DC CoverageBeginDate and CoverageChangeDate
**							07/09/2004		TNB		MODIFIED
**													Added FAST_FORWARD to cursor creation
**							09/21/2004		TNB		Removed sp_ec_dup_productsid_emp for BAFFInPendingEmployeeCoverage
**							12/30/2004		TNB		Modified for MKI. 
**													Any data fields that are marked as Required must be sent.  For the 
													fields that have not changed the following values will need to be 
													sent to prevent Campus from generating an error or changing the 
													current value. Nulls for text, 9s for numeric, 01/01/1900 for dates.
**
*/

set nocount on

DECLARE @iRuleID				int

DECLARE @vcTableName 			varchar(50)
DECLARE @vcFieldName 			varchar(50)
DECLARE @varSql		 			varchar(8000)	/* Store SQL string to execute */

/*
DECLARE	@dtStartDate			datetime
DECLARE	@varSPName				varchar(100)
DECLARE	@varProcessBlock		varchar(255)

SELECT @varSPName = OBJECT_NAME(@@PROCID)


*/

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET 	@intEmployersID 	= 	65		
	SET 	@intJobsID 			= 	625	
*/


EXEC	[dbo].[sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate]	@intEmployersId,
																	@intJobsId,
																	@intFileLoadLogID 	
																	
																	
-------------------------------------------------------------------
-- 'BAFFInEmployees'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployees'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, 
			d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	
			d.mapRulesID

-- Open Cursor --
OPEN  mapFieldFormats_Cursor

FETCH NEXT FROM mapFieldFormats_Cursor into @vcFieldName, @iRuleID

WHILE @@FETCH_STATUS = 0
	BEGIN
		-- Null Check
		IF @iRuleID = 2
			BEGIN
				-- MKI customization
				SET @varSql = 
					'
					UPDATE	tn
					SET		[' + @vcFieldName + '] = PC.[' + @vcFieldName + ']
					FROM	' + @vcTableName + ' AS tn
							INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	tn.[mapJobsID]
															AND	PC.[SSN]		=	tn.[SSN]
															AND	PC.[' + @vcFieldName + '] IS NOT NULL
					WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
					AND		tn.[' + @vcFieldName + '] IS NULL
					'

					--Print (@varSQL)
					EXEC(@varSql)
			
				EXEC sp_ec_nullcheck 			@intJobsID, @vcTableName, @vcFieldName
			END


		-- Numeric Check
		IF @iRuleID = 3
			BEGIN
				-- MKI customization
				SET @varSql = 
					'
					UPDATE	tn
					SET		[' + @vcFieldName + '] = PC.[' + @vcFieldName + ']
					FROM	' + @vcTableName + ' AS tn
							INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	tn.[mapJobsID]
															AND	PC.[SSN]		=	tn.[SSN]
															AND	PC.[' + @vcFieldName + '] IS NOT NULL
					WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
					AND		tn.[' + @vcFieldName + '] LIKE ''9%''
					'

					--Print (@varSQL)
					EXEC(@varSql)
			
					EXEC sp_ec_isnumeric 			@intJobsID, @vcTableName, @vcFieldName
			END


		-- Date Check
		IF @iRuleID = 4
			BEGIN
				-- MKI customization
				SET @varSql = 
					'
					UPDATE	tn
					SET		[' + @vcFieldName + '] = PC.[' + @vcFieldName + ']
					FROM	' + @vcTableName + ' AS tn
							INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]	=	tn.[mapJobsID]
															AND	PC.[SSN]		=	tn.[SSN]
															AND	PC.[' + @vcFieldName + '] IS NOT NULL
					WHERE	tn.[mapJobsID] = ' + CAST(@intJobsID AS varchar) + '
					AND		tn.[' + @vcFieldName + '] = ''01/01/1900''
					'

					--Print (@varSQL)
					EXEC(@varSql)
			
					EXEC sp_ec_isdate_century 		@intJobsID, @vcTableName, @vcFieldName
			END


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


-------------------------------------------------------------------
-- 'DataInBAFFEmployeeAdditionalInformation'
-------------------------------------------------------------------
SET @vcTableName = 'DataInBAFFEmployeeAdditionalInformation'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'

EXEC sp_ec_Employee_Mailing_Address 		@intJobsID, @vcTableName


-------------------------------------------------------------------
-- 'DataInBAFFSalaryIllustration'
-------------------------------------------------------------------
SET @vcTableName = 'DataInBAFFSalaryIllustration'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_ssn 							@intJobsID, @vcTableName, 'SSN'


-------------------------------------------------------------------
-- 'DataInBAFFCOBCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'DataInBAFFCOBCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'


-------------------------------------------------------------------
-- 'DataInBAFFCOBCoverageAssignment'
-------------------------------------------------------------------
SET @vcTableName = 'DataInBAFFCOBCoverageAssignment'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'


-------------------------------------------------------------------
-- 'BAFFInEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInEmployeeCoverage'

--SET @dtStartDate = GETDATE()
--SET	@varProcessBlock = @varSPName + '::Standard Field Formats Edit Check ' + @vcTableName

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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

-- How long does that take
--EXEC sp_util_UpdatePerfInfo 				@intJobsID, @varProcessBlock, @dtStartDate

--SET @dtStartDate = GETDATE()
--SET	@varProcessBlock = @varSPName + '::Additional Edit Check ' + @vcTableName

EXEC sp_ec_codecheck_ProductsID				@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'
EXEC sp_ec_codecheck_OptionsID 				@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'
EXEC sp_ec_codecheck_eeCoverageLevelsID		@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate	@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

-- How long does that take
--EXEC sp_util_UpdatePerfInfo 				@intJobsID, @varProcessBlock, @dtStartDate

--SET @dtStartDate = GETDATE()
--SET	@varProcessBlock = @varSPName + '::sp_ec_eligibility ' + @vcTableName

EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

-- How long does that take
--EXEC sp_util_UpdatePerfInfo 				@intJobsID, @varProcessBlock, @dtStartDate

EXEC sp_ec_MonthlyCost 						@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_FSA_GoalAmount 					@intEmployersID, @intJobsID, @vcTableName

-- EXEC sp_ec_Null_CoverageLevel_ProductType 	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_NotNull_CoverageLevel_ProductType @intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'
EXEC sp_ec_Null_CoverageLevel_OptOut 		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'


-------------------------------------------------------------------
-- 'BAFFInPendingEmployeeCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInPendingEmployeeCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	
			d.mapRulesID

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

EXEC sp_ec_codecheck_ProductsID				@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
-- EXEC sp_ec_dup_productsid_emp 				@intJobsID, @vcTableName, 'SSN', 'ProductsID'

EXEC sp_ec_codecheck_OptionsID				@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'
EXEC sp_ec_codecheck_eeCoverageLevelsID		@intEmployersID, @intJobsID, @vcTableName, 'CoverageLevelsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate	@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'

EXEC sp_ec_eligibility 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_MonthlyCost 						@intEmployersID, @intJobsID, @vcTableName
EXEC sp_ec_FSA_GoalAmount 					@intEmployersID, @intJobsID, @vcTableName

EXEC sp_ec_Null_CoverageLevel_ProductType 	@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_NotNull_CoverageLevel_ProductType @intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'
EXEC sp_ec_Null_CoverageLevel_OptOut 		@intEmployersID, @intJobsID, @vcTableName, 'ProductsID', 'OptionsID'


-------------------------------------------------------------------
-- 'BAFFInDependents'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependents'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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

EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'
EXEC sp_ec_dup_dep_ssn 						@intJobsID, @vcTableName, 'EmployeeSSN', 'SSN'

EXEC sp_ec_state 							@intEmployersID, @intJobsID, @vcTableName, 'State'
EXEC sp_ec_zip		 						@intJobsID, @vcTableName, 'Zip'
EXEC sp_ec_email 							@intJobsID, @vcTableName, 'Email'

EXEC sp_ec_dependentfirstname 				@intJobsID, @vcTableName
EXEC sp_ec_dependentgender 					@intJobsID, @vcTableName
EXEC sp_ec_dependentdob 					@intJobsID, @vcTableName
EXEC sp_ec_dependentaddress 				@intJobsID, @vcTableName
EXEC sp_ec_deprelationid 					@intJobsID, @vcTableName
EXEC sp_ec_MoreThanOneSpouse				@intEmployersID, @intJobsID, @vcTableName, 'EmployeeSSN'

EXEC sp_ec_codecheck_GenderID				@intEmployersID, @intJobsID, @vcTableName, 'Gender'
EXEC sp_ec_codecheck_MaritalStatusID		@intEmployersID, @intJobsID, @vcTableName, 'MaritalStatusID'
EXEC sp_ec_codecheck_DependentRelationID	@intEmployersID, @intJobsID, @vcTableName, 'DependentRelationID'
EXEC sp_ec_codecheck_DependentStatusID		@intEmployersID, @intJobsID, @vcTableName, 'DependentStatusID'

-- phone check
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'HomePhone'
EXEC sp_ec_phone 							@intJobsID, @vcTableName, 'WorkPhone'


-------------------------------------------------------------------
-- 'DataInBAFFDependentAdditionalInformation'
-------------------------------------------------------------------
SET @vcTableName = 'DataInBAFFDependentAdditionalInformation'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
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


EXEC sp_ec_Dependent_Mailing_Address 		@intJobsID, @vcTableName


-------------------------------------------------------------------
-- 'BAFFInDependentCoverage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInDependentCoverage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	
			d.mapRulesID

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

EXEC sp_ec_codecheck_ProductsID				@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'
EXEC sp_ec_dup_productsid_dep 				@intJobsID, @vcTableName, 'DependentsID', 'ProductsID'

-- Illogical Date Condition
EXEC sp_ec_IllogicalDateCondition_BegDate_ChangeDate		@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageChangeDate'
EXEC sp_ec_IllogicalDateCondition_BegDate_EndDate			@intJobsID, @vcTableName, 'CoverageBeginDate', 'CoverageEndDate'
EXEC sp_ec_IllogicalDateCondition_Dep_DOB_CoverageBeginDate	@intJobsID, 'BAFFInDependents', @vcTableName, 'DateOfBirth', 'CoverageBeginDate'

EXEC [dbo].[sp_ec_IllogicalDateCondition_EC_DC_CoverageBeginDate]	
	@intJobsId 			= @intJobsID,
	@varTableName 		= @vcTableName,
	@varDateFieldName 	= 'CoverageBeginDate'

EXEC [dbo].[sp_ec_IllogicalDateCondition_EC_DC_CoverageChangeDate]	
	@intJobsId 			= @intJobsID,
	@varTableName 		= @vcTableName,
	@varDateFieldName 	= 'CoverageChangeDate'

EXEC sp_br_Init_HasCOB 						@intEmployersID, @intJobsID, @vcTableName, 'HasCOB', '0'

EXEC sp_ec_dep_option 						@intEmployersID, @intJobsID, @vcTableName, 'OptionsID'

-- This has to be execute after sp_ec_dep_option stored procedure !!!!!
EXEC sp_ec_dep_product 						@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'

EXEC sp_ec_Non_Dependent_Product			@intEmployersID, @intJobsID, @vcTableName, 'ProductsID'


-------------------------------------------------------------------
-- 'BAFFInBeneficiaryPercentage'
-------------------------------------------------------------------
SET @vcTableName = 'BAFFInBeneficiaryPercentage'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	
			d.mapRulesID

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


EXEC sp_ec_beneficiary_coverage_percents	@intEmployersID, @intJobsID, @vcTableName, 'DependentsID'


-------------------------------------------------------------------
-- 'DataInBAFFNextYearSalaries'
-------------------------------------------------------------------
SET @vcTableName = 'DataInBAFFNextYearSalaries'

-- Declare a cursor to get the mapFieldFormats
DECLARE mapFieldFormats_Cursor CURSOR FAST_FORWARD FOR 
	SELECT	a.FieldName, d.mapRulesID
	FROM	mapFieldFormats a,
			mapTables b,
			mapFieldRules d
	WHERE	d.mapJobsID IN (-1, @intJobsID)
	AND		b.TableName = @vcTableName
	AND		a.mapTablesID = b.mapTablesID
	AND		a.mapFieldFormatsID = d.mapFieldFormatsID
	ORDER BY	
			d.mapRulesID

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


EXEC sp_ec_ssn 								@intJobsID, @vcTableName, 'SSN'

EXEC sp_ec_codecheck_NextYearPayCycleID		@intEmployersID, @intJobsID, @vcTableName, 'PayCycleID'


END

go
dba.stagetodbo
go
