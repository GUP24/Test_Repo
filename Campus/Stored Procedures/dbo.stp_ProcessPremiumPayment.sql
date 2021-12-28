IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_ProcessPremiumPayment]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_ProcessPremiumPayment]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_ProcessPremiumPayment
	@intRecordPositionIn int,
	@decCurrentBalanceIn decimal(18,2),
	@intRecordPositionOut int OUTPUT,
	@decCurrentBalanceOut decimal(18,2) OUTPUT,
	@dtPaymentDate smalldatetime OUTPUT
AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_ProcessPremiumPayment
	-- Purpose	: Process a payment for PERA
	-- Notes	: Release 6.6
	-- Created By	: Carlis Knight
	-- Created On	: 8/29/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

SET NOCOUNT ON

--Begin Declaration Section
DECLARE @intPremiumPaymentID int, @decPaymentAmount decimal(18,2)
--End Declaration Section

BEGIN
	SELECT 	@intPremiumPaymentID = PremiumPaymentID,
		@decPaymentAmount = PaymentAmount,
		@dtPaymentDate = PaymentDate
	FROM	#tblPremiumPayment
	WHERE	ProcessOrder = @intRecordPositionIn
	
	Exec stp_I_PremiumPaymentProcessed @intPremiumPaymentID, -5
	Exec stp_D_PremiumPayment @intPremiumPaymentID
	
	SET @intRecordPositionOut = @intRecordPositionIn + 1
	SET @decCurrentBalanceOut = IsNull(@decCurrentBalanceIn,0) + IsNull(@decPaymentAmount,0)
END

GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO
