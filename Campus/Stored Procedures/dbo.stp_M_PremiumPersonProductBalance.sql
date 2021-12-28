IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_M_PremiumPersonProductBalance]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_M_PremiumPersonProductBalance]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_M_PremiumPersonProductBalance
	@PersonsID int,
	@ProductsID int,
	@Balance decimal(18,2),
	@AuditLogonID int,
	@RowCount int output
AS


/**********************************************************************************************************************************************
--ProcedureName	: stp_M_PremiumPersonProductBalance
	-- Purpose	: Used by Allocation Engine to Update/Insert the balance for a person/product
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/11/2005

	-- Modifications:
	
	Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @PersonsID int,@ProductsID int,@Balance decimal(18,2),@AuditLogonID int,@RowCount int
--Select @PersonsID = 1, @ProductsID = 1, @Balance = 35.25,@AuditLogonID = -2
--End Test Code

BEGIN
	SET NOCOUNT ON

	If exists(SELECT * FROM PremiumPersonProductBalance WHERE PersonsID = @PersonsID AND ProductsID = @ProductsID)
		UPDATE 	PremiumPersonProductBalance
		SET 	Balance = @Balance, AuditLogonID = @AuditLogonID
		WHERE 	PersonsID = @PersonsID AND ProductsID = @ProductsID
	Else
		INSERT INTO PremiumPersonProductBalance (PersonsID,ProductsID,Balance,AuditLogonID)
		VALUES (@PersonsID,@ProductsID,@Balance,@AuditLogonID)

	SET @RowCount = @@RowCount
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
