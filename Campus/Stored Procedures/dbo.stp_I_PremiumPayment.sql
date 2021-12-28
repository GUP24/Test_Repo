IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_PremiumPayment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_PremiumPayment]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_PremiumPayment
	@PersonsID int,
	@EmployersLocationID int,
	@ProductsID int,
	@PaymentAmount decimal(18,2),
	@eePaymentTypeID int,
	@PaymentDate smalldatetime,
	@AuditLogonID int,
	@PremiumPaymentID int output
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_I_PremiumPayment
	-- Purpose	: For PremiumPayment Adjustments made through the web site
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int,@EmployersLocationID int,@ProductsID int,@PaymentAmount decimal(18,2),@eePaymentTypeID int,@PaymentDate smalldatetime,@AuditLogonID int
--Select @PersonsID=1,@EmployersLocationID=1,@ProductsID=1,@PaymentAmount=25,@eePaymentTypeID=5,@PaymentDate=getDate(),@AuditLogonID=-2
--End Test Code

BEGIN
	SET NOCOUNT ON

	SET @PremiumPaymentID = -1

	INSERT INTO PremiumPayment 
		(PersonsID,EmployersLocationID,ProductsID,PaymentAmount,eePaymentTypeID,PaymentDate,AuditLogonID)
	VALUES
		(@PersonsID,@EmployersLocationID,@ProductsID,@PaymentAmount,@eePaymentTypeID,@PaymentDate,@AuditLogonID)

	SET @PremiumPaymentID = @@IDENTITY
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
