IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumPaymentHistory]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumPaymentHistory]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumPaymentHistory
	@PersonsID int,
	@FromDate smalldatetime,
	@ToDate smalldatetime
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumPaymentHistory
	-- Purpose	: Used by Web for Premium Payments History page
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/11/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int,@FromDate smallDateTime,@ToDate smallDateTime
--Select @PersonsID = 1, @FromDate = '1/1/2005', @ToDate = '1/17/2005'
--End Test Code

--Begin Variable Declaration
DECLARE @tblPaymentHistory table(
	ReceiveDate smalldatetime,
	PaymentDate smalldatetime,
	PaymentAmount decimal(18,2),
	ProductName varchar(50),
	LocationName varchar(50),
	PaymentType varchar(50),
	AllocationDate smalldatetime)
--End Variable Declaration
BEGIN
	SET NOCOUNT ON

	INSERT INTO @tblPaymentHistory
	SELECT 	pay.DataChangeDate,
		PaymentDate,PaymentAmount,
		CASE pay.ProductsID WHEN 0 THEN 'ALL' ELSE ProductName END,Name,
		PaymentType,NULL
	FROM	PremiumPayment pay
		LEFT OUTER JOIN Products p on pay.ProductsID = p.ProductsID
		INNER JOIN eePaymentType ee on pay.eePaymentTypeID = ee.eePaymentTypeID
		INNER JOIN EmployersLocation el on pay.EmployersLocationID = el.EmployersLocationID
	WHERE 	PersonsID = @PersonsID
		AND convert(varchar,pay.DataChangeDate,101) BETWEEN @FromDate AND @ToDate
	
	INSERT INTO @tblPaymentHistory
	SELECT 	PaymentLoadDate,PaymentDate,PaymentAmount,
		CASE pay.ProductsID WHEN 0 THEN 'ALL' ELSE ProductName END AS ProductName,Name AS Location,
		PaymentType,pay.DataChangeDate
	FROM	PremiumPaymentProcessed pay
		LEFT OUTER JOIN Products p on pay.ProductsID = p.ProductsID
		INNER JOIN eePaymentType ee on pay.eePaymentTypeID = ee.eePaymentTypeID
		INNER JOIN EmployersLocation el on pay.EmployersLocationID = el.EmployersLocationID
	WHERE 	PersonsID = @PersonsID
		AND convert(varchar,PaymentLoadDate,101) BETWEEN @FromDate AND @ToDate

	SELECT	convert(varchar,ReceiveDate,101) AS [ReceivedDate],
		convert(varchar,PaymentDate,101) AS [PaymentDate],
		PaymentAmount,
		ProductName,
		LocationName,
		PaymentType,
		convert(varchar,AllocationDate,101) AS [AllocationDate]
	FROM	@tblPaymentHistory
	ORDER BY ReceiveDate desc
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
