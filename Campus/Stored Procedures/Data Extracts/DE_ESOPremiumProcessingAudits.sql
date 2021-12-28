if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[DE_ESOPremiumProcessingAudits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_ESOPremiumProcessingAudits]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.DE_ESOPremiumProcessingAudits
	@intEmployersID int,
	@intLoggedOnAdminID int,
	@intAdministrationID int,
	@dtFromDate smalldatetime, 
	@dtToDate smalldatetime
AS
/********************************************************************************
FOR:		DE_ESOPremiumProcessingAudits
VERSION: 1.0
DATE CREATED:	10/4/2005
AUTHOR: 	Carlis Knight
PURPOSE:	ESO Premium Payment Processing Audits

DATE		MODIFIED BY	DESCRIPTION

***********************************************************************************/

SET NOCOUNT ON

-- Begin test data
--DECLARE @dtFromDate smalldatetime, @dtToDate smalldatetime
--SELECT @dtFromDate = '9/16/2005', @dtToDate = '10/1/2005'
-- End test data

-- Begin variable/table declaration section
CREATE Table #tblPremiumProcessing(
	SSN char(11),
	LastName varchar(50),
	FirstName varchar(50),
	TableName varchar(30),
	PersonsID int,
	ProductsID int,
	DataChangeDate smalldatetime,
	AuditLogonID int,
	PremiumPaymentID int,
	EmployersLocationID int,
	PaymentAmount decimal(18,2),
	eePaymentTypeID int,
	PaymentDate smalldatetime,
	PaymentLoadDate smalldatetime,
	LoadLoginID int,
	PremiumAllocationID int,
	AllocationAmount decimal(18,2),
	PaidThroughDate smalldatetime,
	Balance decimal(18,2))
-- End variable/table declaration section

BEGIN
	INSERT 	INTO #tblPremiumProcessing (SSN,LastName,FirstName,PersonsID,ProductsID,DataChangeDate,
		AuditLogonID,TableName,PremiumPaymentID,EmployersLocationID,PaymentAmount,eePaymentTypeID,
		PaymentDate)
	SELECT	SSN, LastName, FirstName, pp.PersonsID, pp.ProductsID, pp.DataChangeDate, pp.AuditLogonID,
		'PremiumPayment', pp.PremiumPaymentID, pp.EmployersLocationID, pp.PaymentAmount, 
		pp.eePaymentTypeID, pp.PaymentDate
	FROM	Persons p
		INNER JOIN PremiumPayment pp ON p.PersonsID = pp.PersonsID
		INNER JOIN (EmployersLocation el 
			INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
			ON p.EmployersLocationID = el.EmployersLocationID
	WHERE	pp.DataChangeDate BETWEEN @dtFromDate AND @dtToDate
		AND p.EmployersID = @intEmployersID
		AND ela.AdministrationID = @intLoggedOnAdminID
		AND pp.AuditLogonID = @intAdministrationID
	
	INSERT 	INTO #tblPremiumProcessing (SSN,LastName,FirstName,PersonsID,ProductsID,DataChangeDate,
		AuditLogonID,TableName,PremiumPaymentID,EmployersLocationID,PaymentAmount,eePaymentTypeID,
		PaymentDate, PaymentLoadDate, LoadLoginID)
	SELECT	SSN, LastName, FirstName, ppp.PersonsID, ppp.ProductsID, ppp.DataChangeDate, ppp.AuditLogonID,
		'PremiumPaymentProcessed', ppp.PremiumPaymentID, ppp.EmployersLocationID, ppp.PaymentAmount, 
		ppp.eePaymentTypeID, ppp.PaymentDate, ppp.PaymentLoadDate, ppp.LoadLoginID
	FROM	Persons p
		INNER JOIN PremiumPaymentProcessed ppp ON p.PersonsID = ppp.PersonsID
		INNER JOIN (EmployersLocation el 
			INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
			ON p.EmployersLocationID = el.EmployersLocationID
	WHERE	ppp.DataChangeDate BETWEEN @dtFromDate AND @dtToDate
		AND p.EmployersID = @intEmployersID
		AND ela.AdministrationID = @intLoggedOnAdminID
		AND ppp.AuditLogonID = @intAdministrationID
	
	INSERT 	INTO #tblPremiumProcessing (SSN,LastName,FirstName,PersonsID,ProductsID,DataChangeDate,
		AuditLogonID,TableName,PremiumAllocationID,AllocationAmount,PaidThroughDate)
	SELECT	SSN, LastName, FirstName, pa.PersonsID, pa.ProductsID, pa.DataChangeDate, pa.AuditLogonID,
		'PremiumAllocation', pa.PremiumAllocationID, pa.AllocationAmount, pa.PaidThroughDate
	FROM	Persons p
		INNER JOIN PremiumAllocation pa ON p.PersonsID = pa.PersonsID
		INNER JOIN (EmployersLocation el 
			INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
			ON p.EmployersLocationID = el.EmployersLocationID
	WHERE	pa.DataChangeDate BETWEEN @dtFromDate AND @dtToDate
		AND p.EmployersID = @intEmployersID
		AND ela.AdministrationID = @intLoggedOnAdminID
		AND pa.AuditLogonID = @intAdministrationID
	
	INSERT 	INTO #tblPremiumProcessing (SSN,LastName,FirstName,PersonsID,ProductsID,DataChangeDate,
		AuditLogonID,TableName,Balance)
	SELECT	SSN, LastName, FirstName, pppb.PersonsID, pppb.ProductsID, pppb.DataChangeDate, pppb.AuditLogonID,
		'PremiumPersonProductBalance', pppb.Balance
	FROM	Persons p
		INNER JOIN PremiumPersonProductBalance pppb ON p.PersonsID = pppb.PersonsID
		INNER JOIN (EmployersLocation el 
			INNER JOIN EmpLocationAdmin ela ON el.EmployersLocationID = ela.EmployersLocationID)
			ON p.EmployersLocationID = el.EmployersLocationID
	WHERE	pppb.DataChangeDate BETWEEN @dtFromDate AND @dtToDate
		AND p.EmployersID = @intEmployersID
		AND ela.AdministrationID = @intLoggedOnAdminID
		AND pppb.AuditLogonID = @intAdministrationID
	
	SELECT	* 
	FROM	#tblPremiumProcessing
	ORDER BY SSN, DataChangeDate
END

DROP TABLE #tblPremiumProcessing
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO