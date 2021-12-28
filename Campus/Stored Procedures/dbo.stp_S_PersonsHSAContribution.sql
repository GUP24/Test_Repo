/******************************************************************************************
PROCEDURE NAME:	stp_S_PersonsHSAContribution
AUTHOR:		Carlis Knight
DATE CREATED:	3/5/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_S_PersonsHSAContribution
	@PersonsID int,
	@ProductsID int,
	@CalendarYear int,
	@EffectiveDate smalldatetime,
	@NextYear int = 0
	

AS

SET NOCOUNT ON

CREATE TABLE #temp	(
					TableFlag				tinyint,
					AssignmentDate			smalldatetime,
					PersonsID				int,
					ProductsID				int,
					CalendarYear			int,
					EmployersID				int,
					EmployerContribution	decimal(9,2),
					PersonContribution		decimal(9,2),
					MaxContributionMonth1	decimal(9,2),
					MaxContributionMonth2	decimal(9,2),
					MaxContributionMonth3	decimal(9,2),
					MaxContributionMonth4	decimal(9,2),
					MaxContributionMonth5	decimal(9,2),
					MaxContributionMonth6	decimal(9,2),
					MaxContributionMonth7	decimal(9,2),
					MaxContributionMonth8	decimal(9,2),
					MaxContributionMonth9	decimal(9,2),
					MaxContributionMonth10	decimal(9,2),
					MaxContributionMonth11	decimal(9,2),
					MaxContributionMonth12	decimal(9,2),
					AppPersonRecordID		int,
					DataChangeDate			smalldatetime,
					AuditLogonID			int,
					TaxFlag					tinyint,
					PayPeriodCostPost		decimal(18,2),
					PayPeriodCostPre		decimal(18,2)
					)

if (@NextYear = 0)
	BEGIN
		INSERT INTO #temp	(
							TableFlag,AssignmentDate,PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
							MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
							MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
							MaxContributionMonth11,MaxContributionMonth12,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
							)
		SELECT	1,AssignmentDate,hsa.PersonsID,hsa.ProductsID,CalendarYear,hsa.EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
				MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
				MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
				hsa.DataChangeDate,hsa.AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
		FROM	PersonCoverage pc
				INNER JOIN PersonsHSAContribution hsa ON pc.PersonsID = hsa.PersonsID AND pc.ProductsID = hsa.ProductsID
		WHERE	pc.PersonsID = @PersonsID
				AND pc.ProductsID = @ProductsID
				AND datepart(yyyy,CoverageChangeDate) = @CalendarYear
				AND CoverageCostChangeDate < @EffectiveDate
				AND hsa.CalendarYear = @CalendarYear

		INSERT INTO #temp	(
							TableFlag,AssignmentDate,PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
							MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
							MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
							MaxContributionMonth11,MaxContributionMonth12,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
							)
		SELECT	1,AssignmentDate,hsa.PersonsID,hsa.ProductsID,CalendarYear,hsa.EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
				MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
				MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
				hsa.DataChangeDate,hsa.AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
		FROM	PersonCoverage pc
				INNER JOIN Products p ON pc.ProductsID = p.ProductsID
				INNER JOIN PersonsHSAContribution hsa ON pc.PersonsID = hsa.PersonsID AND pc.ProductsID = hsa.ProductsID
		WHERE	pc.PersonsID = @PersonsID
				AND pc.ProductsID = @ProductsID
				AND datepart(yyyy,ProductPlanEndDate) = @CalendarYear
				AND CoverageCostChangeDate < @EffectiveDate
				AND hsa.CalendarYear = @CalendarYear

		INSERT INTO #temp	(
							TableFlag,AssignmentDate,PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
							MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
							MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
							MaxContributionMonth11,MaxContributionMonth12,AppPersonRecordID,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
							)
		SELECT	2,AssignmentDate,hsa.PersonsID,hsa.ProductsID,CalendarYear,hsa.EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
				MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
				MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
				hsa.AppPersonRecordID,hsa.DataChangeDate,hsa.AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
		FROM	AppPersonCoverage pc
				INNER JOIN AppPersonsHSAContribution hsa 
					ON pc.PersonsID = hsa.PersonsID AND pc.ProductsID = hsa.ProductsID AND pc.AppPersonRecordID = hsa.AppPersonRecordID
		WHERE	pc.PersonsID = @PersonsID
				AND pc.ProductsID = @ProductsID
				AND datepart(yyyy,CoverageChangeDate) = @CalendarYear
				AND CoverageCostChangeDate < @EffectiveDate
				AND hsa.CalendarYear = @CalendarYear
				AND eeApprovalFlagID = 1

		INSERT INTO #temp	(
							TableFlag,AssignmentDate,PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
							MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
							MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
							MaxContributionMonth11,MaxContributionMonth12,AppPersonRecordID,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
							)
		SELECT	2,AssignmentDate,hsa.PersonsID,hsa.ProductsID,CalendarYear,hsa.EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
				MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
				MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
				hsa.AppPersonRecordID,hsa.DataChangeDate,hsa.AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
		FROM	AppPersonCoverage pc
				INNER JOIN Products p ON pc.ProductsID = p.ProductsID
				INNER JOIN AppPersonsHSAContribution hsa 
					ON pc.PersonsID = hsa.PersonsID AND pc.ProductsID = hsa.ProductsID AND pc.AppPersonRecordID = hsa.AppPersonRecordID
		WHERE	pc.PersonsID = @PersonsID
				AND pc.ProductsID = @ProductsID
				AND datepart(yyyy,ProductPlanEndDate) = @CalendarYear
				AND CoverageCostChangeDate < @EffectiveDate
				AND hsa.CalendarYear = @CalendarYear
				AND eeApprovalFlagID = 1
	END
Else
	BEGIN
		INSERT INTO #temp	(
							TableFlag,AssignmentDate,PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
							MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
							MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
							MaxContributionMonth11,MaxContributionMonth12,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
							)
		SELECT	3,AssignmentDate,hsa.PersonsID,hsa.ProductsID,CalendarYear,hsa.EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
				MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
				MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
				hsa.DataChangeDate,hsa.AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
		FROM	NextYearPersonCoverage pc
				INNER JOIN PersonsHSAContribution hsa ON pc.PersonsID = hsa.PersonsID AND pc.ProductsID = hsa.ProductsID
		WHERE	pc.PersonsID = @PersonsID
				AND pc.ProductsID = @ProductsID
				AND datepart(yyyy,CoverageChangeDate) = @CalendarYear
				AND CoverageCostChangeDate < @EffectiveDate
				AND hsa.CalendarYear = @CalendarYear

		INSERT INTO #temp	(
							TableFlag,AssignmentDate,PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
							MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
							MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
							MaxContributionMonth11,MaxContributionMonth12,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
							)
		SELECT	3,AssignmentDate,hsa.PersonsID,hsa.ProductsID,CalendarYear,hsa.EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
				MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
				MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,
				hsa.DataChangeDate,hsa.AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
		FROM	NextYearPersonCoverage pc
				INNER JOIN NextYearProducts p ON pc.ProductsID = p.ProductsID
				INNER JOIN PersonsHSAContribution hsa ON pc.PersonsID = hsa.PersonsID AND pc.ProductsID = hsa.ProductsID
		WHERE	pc.PersonsID = @PersonsID
				AND pc.ProductsID = @ProductsID
				AND datepart(yyyy,ProductPlanEndDate) = @CalendarYear
				AND CoverageCostChangeDate < @EffectiveDate
				AND hsa.CalendarYear = @CalendarYear
	END

SELECT	TOP 1 PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,
		MaxContributionMonth1,MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,
		MaxContributionMonth6,MaxContributionMonth7,MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,
		MaxContributionMonth11,MaxContributionMonth12,DataChangeDate,AuditLogonID,TaxFlag,PayPeriodCostPost,PayPeriodCostPre
FROM	#temp
ORDER BY AssignmentDate DESC, TableFlag DESC

DROP TABLE #temp