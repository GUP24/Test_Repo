IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_D_PremiumPayment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_D_PremiumPayment]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_D_PremiumPayment
	@premiumPaymentID int

AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_D_PremiumPayment
	-- Purpose	: After the PremiumPayment record is processed and moved to PremiumPaymentProcessed, 
				this procedures deletes the record 
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:
	
Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @premiumPaymentID int
--Set @premiumPaymentID = 1
-- End Test Code

BEGIN
	SET NOCOUNT ON

	DELETE FROM PremiumPayment WHERE PremiumPaymentID = @premiumPaymentID

END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
