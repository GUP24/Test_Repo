SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_BAFFOut_All    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_BAFFOut_All]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_BAFFOut_All]
GO

CREATE PROCEDURE [dbo].[sp_dt_BAFFOut_All]
	@iEmpID 		int,
	@iJobID 		int

/******************************************************************
Purpose :   	This stored procedure will execute all the stored procedures
		that will:
			1) convert data from campus to its original values

Inputs  :		@iEmpID	Employers ID
		@iJobID	Job ID   

Returns :   	None

Authors :	Hung Bui		Created		10/08/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @iErrNo		int 

DECLARE @vcTableName	varchar(30)

----------------------------------
-- BAFFOutEmployees
----------------------------------
SET @vcTableName = 'BAFFOutEmployees'

-- Convert PayCycleID back from Migration

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

-- OrgFieldsValues conversion
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField1ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField2ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField3ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField4ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField5ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField6ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField7ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField8ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField9ID'

-- Convert date to ccyy-mm-dd format
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'DateOfBirth', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'HireDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'AdjustedHireDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'TerminationDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'RetirementDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'LeaveofAbsenceDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'DeathDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'ClassDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'OrgDate1', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'OrgDate2', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'OrgDate3', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'OrgDate4', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'OrgDate5', 101

UPDATE	e
SET		e.EmployersLocationName = el.EmployerKey
FROM		BAFFOutEmployees AS e INNER JOIN camEmployersLocation AS el ON e.mapEmployersID = el.EmployersID 
			AND CAST(e.EmployersLocationName AS int) = el.EmployersLocationID
WHERE	e.mapEmployersID = @iEmpID

PRINT 'Done with BAFFOutEmployees.'

----------------------------------
-- BAFFOutEmployeeCoverage
----------------------------------
SET @vcTableName = 'BAFFOutEmployeeCoverage'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'CoverageBeginDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'CoverageChangeDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'CoverageEndDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'COBRABegin', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'COBRAEnd', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'COBRAPaidThru', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'EventDate', 101

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

-- PNM customization
IF @iEmpID = 51
	BEGIN
		-- Set CoverageLevelsID to 0 if it is Null
		UPDATE	BAFFOutEmployeeCoverage
		SET 		CoverageLevelsID = '0'
		WHERE	mapEmployersID = @iEmpID	-- PNM
		AND		ProductsID IN (7	, 8)		-- Basic AD&D, Additional AD&D
		AND		CoverageLevelsID = Null

		-- Set COB to Null
		UPDATE	BAFFOutEmployeeCoverage
		SET		HasCOB = Null
		WHERE	mapEmployersID = @iEmpID
		AND		HasCOB = '1'
	END

PRINT 'Done with BAFFOutEmployeeCoverage.'

----------------------------------
-- BAFFOutDependents
----------------------------------
SET @vcTableName = 'BAFFOutDependents'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'DateOfBirth', 101

PRINT 'Done with BAFFOutDependents.'

----------------------------------
-- BAFFOutDependentCoverage
----------------------------------
SET @vcTableName = 'BAFFOutDependentCoverage'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'CoverageBeginDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'CoverageChangeDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'CoverageEndDate', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'COBRABegin', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'COBRAEnd', 101
EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'COBRAPaidThru', 101

-- PNM customization
IF @iEmpID = 51
	BEGIN
		-- Set COB to Null
		UPDATE	BAFFOutDependentCoverage
		SET		HasCOB = Null
		WHERE	mapEmployersID = @iEmpID
		AND		HasCOB = '1'
	END

PRINT 'Done with BAFFOutDependentCoverage.'

----------------------------------
-- BAFFOutBenefidicaryPercentage
----------------------------------
SET @vcTableName = 'BAFFOutBenefidicaryPercentage'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

PRINT 'Done with BAFFOutBenefidicaryPercentage.'

-- Put back the original dependents id
update	dco
set	dco.dependentsid = di.dependentsid
-- select	di.dependentsid, do.dependentsid, dco.dependentsid, di.firstname, di.lastname
from	baffindependents as di
		inner join baffoutdependents as do on di.mapemployersid = do.mapemployersid
			and di.employeessn = do.employeessn
			and di.firstname = do.firstname
			and di.lastname = do.lastname
		inner join baffoutdependentcoverage as dco on do.dependentsid = dco.dependentsid
			and do.mapemployersid = dco.mapemployersid
where	di.mapemployersid = @iEmpID
-- order by
-- 	cast(di.dependentsid as int)


update	do
set	do.dependentsid = di.dependentsid
-- select	di.dependentsid, do.dependentsid, di.firstname, di.lastname
from	baffindependents as di
		inner join baffoutdependents as do on di.mapemployersid = do.mapemployersid
			and di.employeessn = do.employeessn
			and di.firstname = do.firstname
			and di.lastname = do.lastname
where	di.mapemployersid = @iEmpID
-- order by
-- 	cast(di.dependentsid as int)

-- Set DependentsID to negative value if that dependent was added thru Campus
update	baffoutdependentcoverage
set	dependentsid = (-1 * dependentsid)
where	dependentsid in
(
select	do.dependentsid
from	baffoutdependents as do
		left join baffindependents as di on di.firstname = do.firstname
			and di.lastname = do.lastname
			and di.dateofbirth = do.dateofbirth
			and di.employeessn = do.employeessn
where	do.mapemployersid = @iEmpID
and	di.mapemployersid is null
)
and	mapemployersid = @iEmpID

-- Set DependentsID to negative value if that dependent was added thru Campus
update	baffoutdependents
set	dependentsid = (-1 * dependentsid)
where	dependentsid in
(
select	do.dependentsid
from	baffoutdependents as do
		left join baffindependents as di on di.firstname = do.firstname
			and di.lastname = do.lastname
			and di.dateofbirth = do.dateofbirth
			and di.employeessn = do.employeessn
where	do.mapemployersid = @iEmpID
and	di.mapemployersid is null
)
and	mapemployersid = @iEmpID

RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

