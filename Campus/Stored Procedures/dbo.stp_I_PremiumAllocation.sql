IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_I_PremiumAllocation]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_I_PremiumAllocation]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_I_PremiumAllocation
	@personsID int,
	@productsID int,
	@allocationAmount decimal(18,2),
	@paidThroughDate smalldatetime,
	@auditLogonID int,
	@premiumAllocationID int output

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_I_PremiumAllocation
	-- Purpose	: Used by the Premium Allocation Engine to insert records for allocations completed.
	-- Notes	: Release 6.5
	-- Created By	: Carlis Knight
	-- Created On	: 1/10/2005

	-- Modifications:

Date			Name			Description

**********************************************************************************************************************************************/

--Begin Test Code 
--Declare @personsID int,@productsID int,@allocationAmount decimal(18,2),@paidThroughDate smalldatetime,@auditLogonID int
--Select @personsID=1,@productsID=-1,@allocationAmount=59.95,@paidThroughDate='1/31/2005',@auditLogonID=-2
--End Test Code


--Begin Variable Declaration
--End Variable Declaration


-- Begin Variable Initialization
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON
	
	INSERT INTO PremiumAllocation (PersonsID,ProductsID,AllocationAmount,PaidThroughDate,AuditLogonID)
	VALUES (@PersonsID,@ProductsID,@AllocationAmount,@PaidThroughDate,@AuditLogonID)

	SET @premiumAllocationID = @@IDENTITY
END

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
