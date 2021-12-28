IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_PremiumPaymentProcessed]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_PremiumPaymentProcessed]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_PremiumPaymentProcessed
	@PremiumPaymentID int,
	@AuditLogonID int
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_I_PremiumPaymentProcessed
	-- Purpose	: Used by Allocation Engine to move processed records to processed table
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/11/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PremiumPaymentID int
--Set @PremiumPaymentID = 1
--End Test Code

BEGIN
	SET NOCOUNT ON

	INSERT INTO PremiumPaymentProcessed
		(PremiumPaymentID,PersonsID,EmployersLocationID,ProductsID,PaymentAmount,
		eePaymentTypeID,PaymentDate,PaymentLoadDate,LoadLoginID,AuditLogonID)
	SELECT 	PremiumPaymentID,PersonsID,EmployersLocationID,ProductsID,PaymentAmount,
		eePaymentTypeID,PaymentDate,DataChangeDate,AuditLogonID,@AuditLogonID
	FROM	PremiumPayment
	WHERE 	PremiumPaymentID = @PremiumPaymentID

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
