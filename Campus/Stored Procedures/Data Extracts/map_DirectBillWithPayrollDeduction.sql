IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[map_DirectBillWithPayrollDeduction]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[map_DirectBillWithPayrollDeduction]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.map_DirectBillWithPayrollDeduction
	@intEmployersID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: map_DirectBillWithPayrollDeduction
	-- Purpose	: Created for CoPERA - DE-05
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 3/3/2005

	-- Modifications:
	
	Date			Name			Description
	6/24/2005		Jason Carden	Changed heading of PaymentDate From: "Date PERA received payment"
																   To: "Date Of Paycheck"

**********************************************************************************************************************************************/

-- Begin Test Data
--DECLARE @intEmployersID int
--SET @intEmployersID = 128
-- End Test Data

-- Begin Variable Declaration
-- End Variable Declaration

-- Begin Variable Initilization
-- End Variable Initilization

BEGIN
	SET NOCOUNT ON

	SELECT	p.SSN AS [SSN],
		p.LastName AS [Last Name],
		p.FirstName AS [First Name],
		CASE p.eePersonStatusID WHEN 11 THEN 'Inactive' ELSE ee.Description END AS [Status],
		p.HireDate AS [1st PERA Membership Contribution],
		p.TerminationDate AS [Terminated PERA Membership],
		p.RetirementDate AS [Retirement Date],
		el.Name AS [Location Name],
		p.LocationChangeDate AS [Location Change Date],
		c.ClassName AS [Class],
		p.ClassDate AS [Class Change Date],
		ofv.OrgFieldValue AS [Pay Type],
		ee1.PaymentType AS [Premium Payment Type],
		el1.Name AS [Location Sent Premium Payment],
		pp.PaymentAmount AS [Premium Payment Amount],
		pp.PaymentDate AS [Date Of Paycheck],
		pp.DataChangeDate AS [Date UP Received]
	FROM	Persons p
		INNER JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN Classes c ON p.eeClassID = c.eeClassID AND p.EmployersID = c.EmployersID
		INNER JOIN (PersonOrgValue pov 
			INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (PremiumPayment pp INNER JOIN EmployersLocation el1 
				ON pp.EmployersLocationID = el1.EmployersLocationID
			INNER JOIN eePaymentType ee1 ON pp.eePaymentTypeID = ee1.eePaymentTypeID)
			ON p.PersonsID = pp.PersonsID
	WHERE 	p.EmployersID = @intEmployersID
		AND pp.eePaymentTypeID = 1
		AND ofv.OrgFieldValue like 'Direct Bill%'
	ORDER BY SSN
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
