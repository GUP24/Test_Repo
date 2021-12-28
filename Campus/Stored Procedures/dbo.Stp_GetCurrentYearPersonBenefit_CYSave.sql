SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[Stp_GetCurrentYearPersonBenefit_CYSave]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[Stp_GetCurrentYearPersonBenefit_CYSave]
GO

CREATE PROCEDURE [dbo].[Stp_GetCurrentYearPersonBenefit_CYSave]
(
	@intPersonsID 	INT,
	@intProductsID 	INT,
	@intEmployersID INT,
	@datEffDate 	SMALLDATETIME,
	@csrResults	CURSOR VARYING OUTPUT
)
/******************************************************************************************
PROCEDURE NAME:	Stp_GetCurrentYearPersonBenefit_CYSave
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/16/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
)7/05/2002	SMANNAM		Modified PayPeriodCost Logic
2/18/2004	SD				Added AppPersonRecordID to the cursor output
03/31/2004	SUBHASH		EventPersonCoverage record is returned for processing
1/11/2005	yogesh			added eeCoverageLevelsID to the return list
********************************************************************************************/

AS
SET NOCOUNT ON

DECLARE @intRowCount 	INT,
	@intOptID	INT
Declare @IsNewHire Int
exec dbo.Stp_IsNewHire @intPersonsID, @IsNewHire Output

-- in case the person is new hire only in CY do not consider him as NH in NY
if exists (Select * from nextyearproducts where productsid = @intProductsID and @datEffDate >= productPlanStartDate and @datEffDate <= productPlanEndDate) and @IsNewHire = 1
	Set @IsNewhire = 0

if Exists(Select * from EventPersonCoverage Where PersonsID = @intPersonsID and ProductsID = @intProductsID and EmployersID = @intEmployersID) OR 
	(Not Exists(Select * from EventPersonCoverage Where PersonsID = @intPersonsID and ProductsID = @intProductsID and EmployersID = @intEmployersID) AND @IsNewHire = 1) -- If NewHire
	Begin
	SET @csrResults = CURSOR
	FORWARD_ONLY STATIC FOR
	SELECT	PCPName1, 
		PCPName2, 
		Case TaxFlag 
			WHEN 0 THEN PayPeriodCostPost
			WHEN 1 THEN PayPeriodCostPre
			WHEN 2 THEN PayPeriodCostPost
		END as PayPeriodCost,		
		GoalAmount, 
		CoverageBegindate, 
		CoverageChangeDate,
		Volume,
		OptionsID,
		PseudoSSN , ProductStartDate, CarrierStartDate,
		EstPCP1Patient, EstPCP2Patient, BillingCode,
		PriorCoverageMonth, AssignmentDate, AppPersonRecordID = -1,
		eeCoverageLevelsID
	FROM EventPersonCoverage 
	WHERE PersonsID = @intPersonsID 
	AND ProductsID = @intProductsID 
	AND EmployersID = @intEmployersID 	
	AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0
	AND (CoverageEndDate IS NULL
	OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0)
	OPEN @csrResults	
	End
else
	Begin
	SELECT @intRowCount  = (SELECT COUNT(*) FROM	AppPersonCoverage 
				WHERE PersonsID = @intPersonsID 
				AND ProductsID = @intProductsID 
				AND EmployersID = @intEmployersID 
				AND eeApprovalFlagID = 1 
				AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0 
				AND (CoverageEndDate IS NULL
					OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0))
	
	IF @intRowCount > 0 
		BEGIN
		SET @csrResults = CURSOR
		FORWARD_ONLY STATIC FOR
		SELECT 	TOP 1 PCPName1, 
			PCPName2,
			Case TaxFlag 
				WHEN 0 THEN PayPeriodCostPost
				WHEN 1 THEN PayPeriodCostPre
				WHEN 2 THEN PayPeriodCostPost
			END as PayPeriodCost,
			GoalAmount, 
			CoverageBegindate,
			CoverageChangeDate,
			Volume,
			OptionsID,   
			PseudoSSN, ProductStartDate, CarrierStartDate,
			EstPCP1Patient, EstPCP2Patient, BillingCode,
			PriorCoverageMonth, AssignmentDate, AppPersonRecordID,
			eeCoverageLevelsID
		FROM	AppPersonCoverage 
		WHERE PersonsID = @intPersonsID 
		AND ProductsID = @intProductsID 
		AND EmployersID = @intEmployersID 
		AND eeApprovalFlagID = 1
		AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0 
		AND (CoverageEndDate IS NULL
			OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0)
		ORDER BY SaveOrder Desc
		OPEN @csrResults	
		END
	ELSE
		BEGIN
		SET @csrResults = CURSOR
		FORWARD_ONLY STATIC FOR
		SELECT	PCPName1, 
			PCPName2, 
			Case TaxFlag 
				WHEN 0 THEN PayPeriodCostPost
				WHEN 1 THEN PayPeriodCostPre
				WHEN 2 THEN PayPeriodCostPost
			END as PayPeriodCost,		
			GoalAmount, 
			CoverageBegindate, 
			CoverageChangeDate,
			Volume,
			OptionsID,
			PseudoSSN , ProductStartDate, CarrierStartDate,
			EstPCP1Patient, EstPCP2Patient, BillingCode,
			PriorCoverageMonth, AssignmentDate, AppPersonRecordID = -1,
			eeCoverageLevelsID
		FROM PersonCoverage 
		WHERE PersonsID = @intPersonsID 
		AND ProductsID = @intProductsID 
		AND EmployersID = @intEmployersID 	
		AND DATEDIFF(DAY, CoverageChangeDate, @datEffDate) >= 0
		AND (CoverageEndDate IS NULL
		OR DATEDIFF(DAY, @datEffDate, CoverageEndDate) > 0)
		OPEN @csrResults	
		END
	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
