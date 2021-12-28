IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[DE_PremiumProcessingContributionsByLocation]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[DE_PremiumProcessingContributionsByLocation]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE eeCampus.DE_PremiumProcessingContributionsByLocation
	@intEmployersID int,
	@intAdministrationID int,
	@intEmployersLocationID int,
	@dtFromDate smalldatetime,
	@dtToDate smalldatetime
AS


/**********************************************************************************************************************************************
--ProcedureName	: DE_PremiumProcessingContributionsByLocation
	-- Purpose	: Created for CoPERA - DE-08
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 3/7/2005

	-- Modifications:
	
	Date			Name			Description
	6/24/2005		Jason Carden	Changed heading of PaymentDate From: "Date PERA received payment"
																   To: "Date Of Paycheck"

**********************************************************************************************************************************************/

-- Begin Test Data
--DECLARE @intEmployersID int,@intAdministrationID int,@intEmployersLocationID int,@dtFromDate smalldatetime,@dtToDate smalldatetime
--SELECT @intEmployersID=1,@intAdministrationID=3,@intEmployersLocationID=1,@dtFromDate='2/1/2005',@dtToDate='2/28/2005'
-- End Test Data

-- Begin Variable Declaration
CREATE Table #tblContributions(
	SSN char(11),
	LastName varchar(50),
	FirstName varchar(50),
	Status varchar(40),
	HireDate char(10),
	TerminationDate char(10),
	RetirementDate char(10),
	LocationName varchar(50),
	LocationChangeDate char(10),
	ClassName varchar(50),
	ClassDate char(10),
	OrgFieldValue varchar(100),
	PaymentType varchar(50),
	PaymentLocationName varchar(50),
	PaymentAmount decimal(18,2),
	PaymentDate char(10),
	PaymentLoadDate char(10))

BEGIN
	SET NOCOUNT ON

	INSERT INTO #tblContributions
	SELECT	p.SSN,
		p.LastName,
		p.FirstName,
		ee.Description,
		convert(varchar,p.HireDate,101),
		convert(varchar,p.TerminationDate,101),
		convert(varchar,p.RetirementDate,101),
		el.Name,
		convert(varchar,p.LocationChangeDate,101),
		c.ClassName,
		convert(varchar,p.ClassDate,101),
		ofv.OrgFieldValue,
		eePP.PaymentType,
		elPP.Name,
		pp.PaymentAmount,
		convert(varchar,pp.PaymentDate,101),
		convert(varchar,pp.DataChangeDate,101)
	FROM 	Persons p
		INNER JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		INNER JOIN Classes c ON p.EmployersID = c.EmployersID AND p.eeClassID = c.eeClassID
		INNER JOIN (EmployersLocation el 
			INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
			ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (PremiumPayment pp
			INNER JOIN EmployersLocation elPP
				ON pp.EmployersLocationID = elPP.EmployersLocationID
			INNER JOIN eePaymentType eePP 
				ON pp.eePaymentTypeID = eePP.eePaymentTypeID)
			ON p.PersonsID = pp.PersonsID
	WHERE	p.EmployersID = @intEmployersID
		AND ela.AdministrationID = @intAdministrationID
		AND pp.EmployersLocationID = @intEmployersLocationID
		AND convert(varchar,pp.DataChangeDate,101) BETWEEN @dtFromDate AND @dtToDate

	INSERT INTO #tblContributions
	SELECT	p.SSN,
		p.LastName,
		p.FirstName,
		ee.Description,
		convert(varchar,p.HireDate,101),
		convert(varchar,p.TerminationDate,101),
		convert(varchar,p.RetirementDate,101),
		el.Name,
		convert(varchar,p.LocationChangeDate,101),
		c.ClassName,
		convert(varchar,p.ClassDate,101),
		ofv.OrgFieldValue,
		eePP.PaymentType,
		elPP.Name,
		pp.PaymentAmount,
		convert(varchar,pp.PaymentDate,101),
		convert(varchar,pp.PaymentLoadDate,101)
	FROM 	Persons p
		INNER JOIN eePersonStatus ee ON p.eePersonStatusID = ee.eePersonStatusID
		INNER JOIN Classes c ON p.EmployersID = c.EmployersID AND p.eeClassID = c.eeClassID
		INNER JOIN (EmployersLocation el 
			INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
			ON p.EmployersLocationID = el.EmployersLocationID
		INNER JOIN (PersonOrgValue pov INNER JOIN OrgFieldsValues ofv ON pov.OrgField1ID = ofv.OrgFieldID)
			ON p.PersonsID = pov.PersonsID
		INNER JOIN (PremiumPaymentProcessed pp
			INNER JOIN EmployersLocation elPP
				ON pp.EmployersLocationID = elPP.EmployersLocationID
			INNER JOIN eePaymentType eePP 
				ON pp.eePaymentTypeID = eePP.eePaymentTypeID)
			ON p.PersonsID = pp.PersonsID
	WHERE	p.EmployersID = @intEmployersID
		AND ela.AdministrationID = @intAdministrationID
		AND pp.EmployersLocationID = @intEmployersLocationID
		AND convert(varchar,pp.PaymentLoadDate,101) BETWEEN @dtFromDate AND @dtToDate

	SELECT	SSN AS [SSN],
		LastName AS [Last Name],
		FirstName AS [First Name],
		Status AS [Status],
		HireDate AS [1st PERA Membership Contribution],
		TerminationDate AS [Terminated PERA Membership],
		RetirementDate AS [Retirement Date],
		LocationName AS [Location Name],
		LocationChangeDate AS [Location Change Date],
		ClassName AS [Class],
		ClassDate AS [Class Change Date],
		OrgFieldValue AS [Pay Type],
		PaymentType AS [Premium Payment Type],
		PaymentLocationName AS [Location Sent Premium Payment],
		PaymentAmount AS [Premium Payment Amount],
		PaymentDate AS [Date Of Paycheck],
		PaymentLoadDate AS [Date UP Received]
	FROM 	#tblContributions
	ORDER BY SSN, PaymentLoadDate, PaymentDate, PaymentAmount

	DROP TABLE #tblContributions
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO