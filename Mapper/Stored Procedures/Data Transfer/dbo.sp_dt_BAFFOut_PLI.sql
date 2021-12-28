SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_BAFFOut_PLI    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_BAFFOut_PLI]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_BAFFOut_PLI]
GO

CREATE PROCEDURE [dbo].[sp_dt_BAFFOut_PLI]
	@iEmpID 		int,
	@iJobID 		int

/******************************************************************
Purpose :   	This stored procedure will execute all the stored procedures
		that will:
			1) convert data from campus to its original values

Inputs  :		@iEmpID	Employers ID
		@iJobID	Job ID   

Returns :   	None

Authors :	Hung Bui		Created		08/17/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @vcTableName	varchar(30)

----------------------------------
-- BAFFOutEmployees
----------------------------------
SET @vcTableName = 'BAFFOutEmployees'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

-- OrgFieldsValues
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField1ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField2ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField3ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField4ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField5ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField6ID'
EXEC sp_br_OrgFieldsValues_Reverse @iEmpID, @iJobID, @vcTableName, 'OrgField7ID'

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

----------------------------------
-- BAFFOutDependents
----------------------------------
SET @vcTableName = 'BAFFOutDependents'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

EXEC sp_br_ChangeDateFormat @iEmpID, @iJobID, @vcTableName, 'DateOfBirth', 101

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

----------------------------------
-- BAFFOutBenefidicaryPercentage
----------------------------------
SET @vcTableName = 'BAFFOutBeneficiaryPercentage'

-- Reverse the conversion process
EXEC sp_Conversion_Reverse @iEmpID, @iJobID, @vcTableName

PRINT 'Done with BAFFOutBeneficiaryPercentage.'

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

