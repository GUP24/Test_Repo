
SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.stp_P_NextYearDefaultAllocation
	@EmployersID int, 
	@PersonsID int, 
	@ProductsID int, 
	@ProcessFlag int, 
	@HireDate smalldatetime	

AS

/**********************************************************************************************************************************************
--ProcedureName	: stp_P_NextYearDefaultAllocation
	-- Purpose	: Assign Automatic Products after AE begins for individuals who have not already received them.
			  Assign Defaults after AE ends for individuals who did not elect them.
	-- Notes		: 
	-- Created By	: Carlis Knight
	-- Created On	: 10/31/2007

	-- Modifications:
	
Date			Name			Description
1/19/2010		Subhash			Release 10.02 - Grace period enhancement changes included for non-automatic benefits processing (@ReturnVal=2)
**********************************************************************************************************************************************/
SET NOCOUNT ON

DECLARE	@intProductEligible int, @ReturnVal tinyint

-- Check Product Eligibility for this person... Added on 8/12/2002
EXEC stp_ProductEligible @PersonsID, @EmployersID, @ProductsID, 1, @HireDate, 1, @intProductEligible OUTPUT

If (@intProductEligible = 1)
	EXEC stp_I_ContinueMyBenefitsByProduct @PersonsID, @ProductsID, -5, 2, @ProcessFlag, '', @ReturnVal OUTPUT

If @ReturnVal != 2
	INSERT INTO NextYearDefaultAllocationProcessed (EmployersID, PersonsID, ProductsID, AuditLogonID)
	Values		(@EmployersID, @PersonsID, @ProductsID, -5)

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

