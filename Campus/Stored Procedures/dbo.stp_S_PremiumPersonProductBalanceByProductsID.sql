IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_S_PremiumPersonProductBalanceByProductsID]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_S_PremiumPersonProductBalanceByProductsID]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_S_PremiumPersonProductBalanceByProductsID
	@PersonsID int,
	@ProductsID int,
	@Balance decimal(18,2) output
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_S_PremiumPersonProductBalanceByProductsID
	-- Purpose	: Used on web Premium Payment Page page to get the current balance in order to calculate a new balance
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int, @productsID int, @balance decimal(18,2)
--Select @PersonsID = 1, @productsID = 4
--End Test Code

BEGIN
	SET NOCOUNT ON

	SELECT 	@Balance = Balance
	FROM	PremiumPersonProductBalance 
	WHERE 	PersonsID = @PersonsID AND ProductsID = @ProductsID

	Set @Balance = IsNull(@Balance,0)
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
