IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumPayment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumPayment]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumPayment
	@PersonsID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumPayment
	-- Purpose	: For the Web summary and/or the Engine Processing
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2004

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int
--Select @PersonsID = 1
--End Test Code

--Begin Variable Declaration 
Declare @tblPremiumPayment table(
	ProductName varchar(50),
	DataChangeDate smalldatetime,
	PaymentDate smalldatetime,
	PaymentAmount decimal(18,2),
	LocationName varchar(50),
	PaymentType varchar(50))
--End Variable Declaration

BEGIN
	SET NOCOUNT ON

	INSERT INTO @tblPremiumPayment
	SELECT	'ALL',Null,Null,Balance,Null,'Prior Balance'
	FROM	PremiumPersonProductBalance 
	WHERE	PersonsID = @PersonsID
		AND ProductsID = 0

	INSERT INTO @tblPremiumPayment
	SELECT	IsNull(ProductName,'ALL'),
		convert(varchar, pay.DataChangeDate,101),
		PaymentDate,PaymentAmount,el.Name AS LocationName,PaymentType
	FROM	PremiumPayment pay
		INNER JOIN eePaymentType ee on pay.eePaymentTypeID = ee.eePaymentTypeID
		LEFT OUTER JOIN Products p on pay.ProductsID = p.ProductsID
		LEFT OUTER JOIN EmployersLocation el on pay.EmployersLocationID = el.EmployersLocationID
	WHERE 	pay.PersonsID = @PersonsID 

	SELECT 	ProductName, DataChangeDate, PaymentDate, PaymentAmount, LocationName, PaymentType
	FROM	@tblPremiumPayment
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO