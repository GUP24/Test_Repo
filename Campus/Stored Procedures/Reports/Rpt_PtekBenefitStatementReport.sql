if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_PtekBenefitStatementReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_PtekBenefitStatementReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



/**************************************************************************************************
FOR:		Rpt_PtekBenefitStatementReport
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[11/05/02] 
AUTHOR: 	[Jigmet Chospail]
DESCRIPTION:	Show benefits for employees of a location 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/22/2003	sdarisipudi	Changed to V5.0
7/31/2003	pphillips	Added Current Benefit processing.  TTWEB #4550
11/13/2003	sdarisipudi	Terminated Persons are excluded as per spec.
10/3/2005	Carlis		Filtered out terminated PPC records from subqueries (TD #4851)
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_PtekBenefitStatementReport 
(@Period int, @LocationID int, @AdminID int, @EmployersID int, @GroupID int)

AS

SET NOCOUNT ON

CREATE TABLE #TEMP(
FirstName varchar(50), MiddleName varchar(15), LastName varchar(50), SSN varchar(11), Address1 varchar(50), Address2 varchar(50), City varchar(40), State char(2), PostalCode varchar(10), 
TypePlan varchar(255), Coverage varchar(50), MDVcost decimal(18,2), HCppp decimal(18,2), HCOptOut varchar(6), HCtot decimal(18,2),
DCppp decimal(18,2), DCOptOut varchar(6), DCtot decimal(18,2), Xssal int, 
eelifeamt decimal(18,2), eelifeOptOut varchar(6), eelifePending varchar(7), eelifeppp decimal(18,2),
splifeamt varchar(255), splifeOptOut varchar(6), splifePending varchar(7), splifeppp decimal(18,2),
chlifeamt varchar(255), chlifeppp decimal(18,2), chlifeOptOut varchar(6), chlifePending varchar(7))

-- If next year coverage has pending record then show the pending amount as the elected amount . If this pending amount is approved then don't show pending text else show 'pending'.
IF @Period = 2 
  BEGIN
	INSERT INTO #TEMP
	SELECT 	P.FirstName,
		P.MiddleName,
		P.LastName,
		P.SSN,
		P.Address AS Address1,
		P.Address2,
		P.City,
		P.State,
		P.Zip AS [PostalCode],
		O1.OptionName AS [TypePlan],
		OC.CoverageName AS [Coverage],
		CASE	PC1.TaxFlag
			WHEN	1 THEN PC1.PayPeriodCostPre
			ELSE PC1.PayPeriodCostPost
		END AS [MDVcost],
		CASE 	PC2.TaxFlag
			WHEN	1 THEN PC2.PayPeriodCostPre
			ELSE PC2.PayPeriodCostPost	
		END AS [HCppp],
		CASE O2.OptOutFlag 
			WHEN	1 	THEN 'OptOut'
			ELSE ''
		END AS [HCOptOut],
		PC2.Volume AS [HCtot],
		CASE 	PC3.TaxFlag
			WHEN	1 THEN PC3.PayPeriodCostPre
			ELSE PC3.PayPeriodCostPost	
		END AS [DCppp],
		CASE O3.OptOutFlag 
			WHEN	1 	THEN 'OptOut'
			ELSE ''
		END AS [DCOptOut],
		PC3.Volume AS [DCtot],

		CASE 	WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID ) THEN	
				(
				SELECT
					CASE 	NextYearOptions.EmployerKey
						WHEN '3' THEN 0
						WHEN '4' THEN 1
						WHEN '5' THEN 2
						WHEN '6' THEN 3
						WHEN '7' THEN 4
					END
				FROM		NextYearPendingPersCoverage PPC 
						INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = PPC.OptionsID
				WHERE	PPC.PersonsCoverageID = PC4.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				CASE O4.EmployerKey
					WHEN '3' THEN 0
					WHEN '4' THEN 1
					WHEN '5' THEN 2
					WHEN '6' THEN 3
					WHEN '7' THEN 4
				END 
			END	AS [Xssal],	

		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID ) 
				THEN 
					(	SELECT 	Volume 
						FROM 	NextYearPendingPersCoverage 
						WHERE 	PersonsCoverageID = PC4.PersonsCoverageID
							AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
					)
				ELSE			
					PC4.Volume 
		END	AS [eelifeamt],

		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID ) 
				THEN
					(SELECT 	
						CASE	OptOutFlag
							WHEN 1 THEN 'OptOut'
							ELSE	''
						END	
					FROM		NextYearOptions NYO
							INNER JOIN NextYearPendingPersCoverage NYPC ON NYPC.OptionsID = NYO.OptionsID
					WHERE	NYPC.PersonsCoverageID = PC4.PersonsCoverageID
						AND (NYPC.CoverageEndDate IS NULL OR NYPC.CoverageEndDate > getdate())
					)
				ELSE 	
					(
						CASE	O4.OptOutFlag
							WHEN 1 THEN 'OptOut'
							ELSE	''
						END	
					)
		END AS [eelifeOptOut],
			
		CASE	WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID AND PPC.eeApprovalFlagID = 2)
				THEN
					'Pending'
				ELSE 	''
		END AS [eelifePending],
		CASE WHEN P.PersonsID IN (SELECT PersonsID FROM NextYearPendingPersCoverage PPC  WHERE PPC.ProductsID = PR4.ProductsID) 
			THEN
				(SELECT 
					CASE	PPC.TaxFlag
						WHEN	1 THEN PPC.PayPeriodCostPre
						ELSE PPC.PayPeriodCostPost
					END
				FROM 		NextYearPendingPersCoverage PPC 
				WHERE	PPC.PersonsCoverageID = PC4.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				(CASE	PC4.TaxFlag
					WHEN	1 THEN PC4.PayPeriodCostPre
					ELSE PC4.PayPeriodCostPost
				END
				)
		END AS [eelifeppp],

		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR5.ProductsID ) 
				THEN 
					(
						SELECT 	CASE NextYearOptions.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE NextYearOptions.OptionName  
							END
						FROM 		NextYearPendingPersCoverage 
								INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = NextYearPendingPersCoverage.OptionsID
						WHERE 	PersonsCoverageID = PC5.PersonsCoverageID
							AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
					)
				ELSE			
					(
						SELECT	CASE NextYearOptions.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE NextYearOptions.OptionName  
							END
						FROM		NextYearOptions
						WHERE	OptionsID = PC5.OptionsID
								AND NextYearOptions.EmployersID = PC5.EmployersID
					)
		END	AS [splifeamt],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR5.ProductsID ) 
				THEN
					(SELECT 
						CASE	OptOutFlag
							WHEN 1 THEN 'OptOut'
							ELSE	''
						END	
					FROM		NextYearOptions NYO
							INNER JOIN NextYearPendingPersCoverage NYPC ON NYPC.OptionsID = NYO.OptionsID
					WHERE	NYPC.PersonsCoverageID = PC5.PersonsCoverageID
						AND (NYPC.CoverageEndDate IS NULL OR NYPC.CoverageEndDate > getdate())
					)
				ELSE 	
					(
						CASE	O5.OptOutFlag
							WHEN 1 THEN 'OptOut'
							ELSE	''
						END	
					)
		END AS [splifeOptOut],	
		CASE	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR5.ProductsID AND PPC.eeApprovalFlagID = 2) 
				THEN	 'Pending'
				ELSE 	''
		END AS [splifePending],
		CASE WHEN P.PersonsID IN (SELECT PersonsID FROM NextYearPendingPersCoverage PPC  WHERE PPC.ProductsID = PR5.ProductsID) 
			THEN
				(SELECT
					CASE	PPC.TaxFlag
						WHEN	1 THEN PPC.PayPeriodCostPre
						ELSE PPC.PayPeriodCostPost
					END
				FROM 		NextYearPendingPersCoverage PPC 
				WHERE 	PPC.PersonsCoverageID = PC5.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				(CASE	PC5.TaxFlag
					WHEN	1 THEN PC5.PayPeriodCostPre
					ELSE PC5.PayPeriodCostPost
				END
				)
		END AS [splifeppp],

		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PC6.ProductsID ) 
				THEN 
					(
						SELECT 	CASE NextYearOptions.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE NextYearOptions.OptionName
							END
						FROM 		NextYearPendingPersCoverage 
								INNER JOIN NextYearOptions ON NextYearOptions.OptionsID = NextYearPendingPersCoverage.OptionsID
						WHERE 	PersonsCoverageID = PC6.PersonsCoverageID
							AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
					)
				ELSE			
					(
						SELECT	CASE NextYearOptions.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE NextYearOptions.OptionName
							END
						FROM		NextYearOptions
						WHERE	OptionsID = PC6.OptionsID
								AND NextYearOptions.EmployersID = PC6.EmployersID
					)
		END	AS  [chlifeamt],

		CASE WHEN P.PersonsID IN (SELECT PersonsID FROM NextYearPendingPersCoverage PPC  WHERE PPC.ProductsID = PR6.ProductsID) 
			THEN
				(SELECT 
					CASE	PPC.TaxFlag
						WHEN	1 THEN PPC.PayPeriodCostPre
						ELSE PPC.PayPeriodCostPost
					END
				FROM 		NextYearPendingPersCoverage PPC 
				WHERE 	PPC.PersonsCoverageID = PC6.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				(CASE	PC6.TaxFlag
					WHEN	1 THEN PC6.PayPeriodCostPre
					ELSE PC6.PayPeriodCostPost
				END
				)
		END AS [chlifeppp],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR6.ProductsID ) 
				THEN
					(SELECT 	
						CASE	OptOutFlag
							WHEN 1 THEN 'OptOut'
							ELSE	''
						END	
					FROM		NextYearOptions NYO
							INNER JOIN NextYearPendingPersCoverage NYPC ON NYPC.OptionsID = NYO.OptionsID
					WHERE
							NYPC.PersonsCoverageID = PC6.PersonsCoverageID
							AND (NYPC.CoverageEndDate IS NULL OR NYPC.CoverageEndDate > getdate())
					)
				ELSE 	
					(
						CASE	O6.OptOutFlag
							WHEN 1 THEN 'OptOut'
							ELSE	''
						END	
					)
		END AS [chlifeOptOut],
		CASE	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM NextYearPendingPersCoverage PPC WHERE PPC.ProductsID = PR6.ProductsID AND PPC.eeApprovalFlagID = 2) 
				THEN 	'Pending'
				ELSE 	''
		END AS [chlifePending]


FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		LEFT JOIN 	(
					NextYearPersonCoverage PC1 
					INNER JOIN NextYearProducts PR1 ON PC1.ProductsID = PR1.ProductsID AND (PC1.CoverageEndDate IS NULL OR PC1.CoverageEndDate > PR1.ProductPlanStartDate) 
						AND PR1.EmployerKey = '1' -- Medical/Dental/Vision
						INNER JOIN NextYearOptions O1  ON O1.OptionsID = PC1.OptionsID
					LEFT JOIN NextYearOptionsCvgLevels OC ON OC.eeCoverageLevelsID = PC1.eeCoverageLevelsID
						AND O1.OptionsID = OC.OptionsID
				)	
					ON PC1.PersonsID = P.PersonsID							
		LEFT JOIN 	(
					NextYearPersonCoverage PC2 
					INNER JOIN NextYearProducts PR2 ON PC2.ProductsID = PR2.ProductsID AND (PC2.CoverageEndDate IS NULL OR PC2.CoverageEndDate > PR2.ProductPlanStartDate)
						AND PR2.EmployerKey  = '19' -- Healthcare Spending Account
					INNER JOIN NextYearOptions O2  ON O2.OptionsID = PC2.OptionsID
				)	
					ON PC2.PersonsID = P.PersonsID	

		LEFT JOIN 	(
					NextYearPersonCoverage PC3 
					INNER JOIN NextYearProducts PR3 ON PC3.ProductsID = PR3.ProductsID AND (PC3.CoverageEndDate IS NULL OR PC3.CoverageEndDate > PR3.ProductPlanStartDate)
						AND PR3.EmployerKey = '20' -- Dependentcare Spending Account
					INNER JOIN NextYearOptions O3  ON O3.OptionsID = PC3.OptionsID
				)	
					ON PC3.PersonsID = P.PersonsID	
		LEFT JOIN 	(
					NextYearPersonCoverage PC4 
					INNER JOIN NextYearProducts PR4 ON PC4.ProductsID = PR4.ProductsID AND (PC4.CoverageEndDate IS NULL OR PC4.CoverageEndDate > PR4.ProductPlanStartDate)
						AND PR4.EmployerKey = '14' -- Employee voluntary life
					INNER JOIN NextYearOptions O4  ON O4.OptionsID = PC4.OptionsID
				)	
					ON PC4.PersonsID = P.PersonsID	
		LEFT JOIN 	(
					NextYearPersonCoverage PC5 
					INNER JOIN NextYearProducts PR5 ON PC5.ProductsID = PR5.ProductsID AND (PC5.CoverageEndDate IS NULL OR PC5.CoverageEndDate > PR5.ProductPlanStartDate)
						AND PR5.EmployerKey = '16' -- Spouse voluntary life
					INNER JOIN NextYearOptions O5  ON O5.OptionsID = PC5.OptionsID
				)	
					ON PC5.PersonsID = P.PersonsID	
		LEFT JOIN 	(
					NextYearPersonCoverage PC6 
					INNER JOIN NextYearProducts PR6 ON PC6.ProductsID = PR6.ProductsID AND (PC6.CoverageEndDate IS NULL OR PC6.CoverageEndDate > PR6.ProductPlanStartDate)
						AND PR6.EmployerKey = '18' -- Child voluntary life
					INNER JOIN NextYearOptions O6  ON O6.OptionsID = PC6.OptionsID
				)	
					ON PC6.PersonsID = P.PersonsID	
WHERE
		EA.AdministrationID = @AdminID
		AND P.EmployersLocationID = @LocationID
		AND P.EmployersID = @EmployersID
		AND (P.TerminationDate IS NULL OR P.TerminationDate > getdate())
		AND (	EXISTS
				(
					SELECT 	*
					FROM		NextYearPersonCoverage NPC
							INNER JOIN NextYearProducts NYP ON NPC.ProductsID = NYP.ProductsID
					WHERE	PersonsID = P.PersonsID
							AND 	NYP.EmployerKey IN ('1','19','20','14','16','18')	
							AND	(NPC.CoverageEndDate IS NULL OR NPC.CoverageEndDate > NYP.ProductPlanStartDate)
				) 
			OR
			EXISTS
				(
					SELECT 	*
					FROM		NextYearPendingPersCoverage NPC
							INNER JOIN NextYearProducts NYP ON NPC.ProductsID = NYP.ProductsID
					WHERE	PersonsID = P.PersonsID
							AND 	NYP.EmployerKey IN ('1','19','20','14','16','18')	
							AND	(NPC.CoverageEndDate IS NULL OR NPC.CoverageEndDate > NYP.ProductPlanStartDate)
				) 
		         )	-- The Person Should have atleast one coverage either current or pending
  END

	-- Get Current Year Benefit Information  
ELSE

  BEGIN
	INSERT INTO #TEMP
	SELECT 	P.FirstName,
		P.MiddleName,
		P.LastName,
		P.SSN,
		P.Address AS Address1,
		P.Address2,
		P.City,
		P.State,
		P.Zip AS [PostalCode],
		O1.OptionName AS [TypePlan],
		OC.CoverageName AS [Coverage],
		CASE	PC1.TaxFlag
			WHEN	'1' THEN PC1.PayPeriodCostPre
			ELSE PC1.PayPeriodCostPost
		END AS [MDVcost],
		CASE 	PC2.TaxFlag
			WHEN	'1' THEN PC2.PayPeriodCostPre
			ELSE PC2.PayPeriodCostPost	
		END AS [HCppp],
		CASE O2.OptOutFlag 
			WHEN	'1' 	THEN 'OptOut'
			ELSE ''
		END AS HCOptOut,
		PC2.Volume AS [HCtot],
		CASE 	PC3.TaxFlag
			WHEN	'1' THEN PC3.PayPeriodCostPre
			ELSE PC3.PayPeriodCostPost	
		END AS [DCppp],
		CASE O3.OptOutFlag 
			WHEN	'1' 	THEN 'OptOut'
			ELSE ''
		END AS DCOptOut,
		PC3.Volume AS [DCtot],
		CASE 	WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID ) THEN	
				(
				SELECT
					CASE 	Options.EmployerKey
						WHEN 3 THEN 0
						WHEN 4 THEN 1
						WHEN 5 THEN 2
						WHEN 6 THEN 3
						WHEN 7 THEN 4
					END
				FROM		PendingPersCoverage PPC 
						INNER JOIN Options ON Options.OptionsID = PPC.OptionsID
				WHERE	PPC.PersonsCoverageID = PC4.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				CASE O4.EmployerKey
					WHEN 3 THEN 0
					WHEN 4 THEN 1
					WHEN 5 THEN 2
					WHEN 6 THEN 3
					WHEN 7 THEN 4
				END 
			END	AS [Xssal],	
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID ) 
				THEN 
					(	SELECT 	Volume 
						FROM 	PendingPersCoverage 
						WHERE 	PersonsCoverageID = PC4.PersonsCoverageID
							AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
					)
				ELSE			
					PC4.Volume 
		END	AS [eelifeamt],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID ) 
				THEN
					(SELECT 	
						CASE	OptOutFlag
							WHEN '1' THEN 'OptOut'
							ELSE	''
						END	
					FROM		Options NYO
							INNER JOIN PendingPersCoverage NYPC ON NYPC.OptionsID = NYO.OptionsID
					WHERE	NYPC.PersonsCoverageID = PC4.PersonsCoverageID
						AND (NYPC.CoverageEndDate IS NULL OR NYPC.CoverageEndDate > getdate())

					)
				ELSE 	
					(
						CASE	O4.OptOutFlag
							WHEN '1' THEN 'OptOut'
							ELSE	''
						END	
					)
		END AS eelifeOptOut,
			
		CASE	WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR4.ProductsID AND PPC.eeApprovalFlagID = 2)
				THEN
					'Pending'
				ELSE 	''
		END
		AS eelifePending,
		CASE WHEN P.PersonsID IN (SELECT PersonsID FROM PendingPersCoverage PPC  WHERE PPC.ProductsID = PR4.ProductsID) 
			THEN
				(SELECT 
					CASE	PPC.TaxFlag
						WHEN	'1' THEN PPC.PayPeriodCostPre
						ELSE PPC.PayPeriodCostPost
					END
				FROM 		PendingPersCoverage PPC 
				WHERE	PPC.PersonsCoverageID = PC4.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				(CASE	PC4.TaxFlag
					WHEN	'1' THEN PC4.PayPeriodCostPre
					ELSE PC4.PayPeriodCostPost
				END
				)
		END AS [eelifeppp],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR5.ProductsID ) 
				THEN 
					(
						SELECT 	Case Options.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE Options.OptionName
							END
						FROM 		PendingPersCoverage 
								INNER JOIN Options ON Options.OptionsID = PendingPersCoverage.OptionsID
						WHERE 	PersonsCoverageID = PC5.PersonsCoverageID
							AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
					)
				ELSE			
					(
						SELECT	Case Options.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE Options.OptionName
							END
						FROM		Options
						WHERE	OptionsID = PC5.OptionsID
								AND Options.EmployersID = PC5.EmployersID
					)
		END	AS [splifeamt],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR5.ProductsID ) 
				THEN
					(SELECT 
						CASE	OptOutFlag
							WHEN '1' THEN 'OptOut'
							ELSE	''
						END	
					FROM		Options NYO
							INNER JOIN PendingPersCoverage NYPC ON NYPC.OptionsID = NYO.OptionsID
					WHERE	NYPC.PersonsCoverageID = PC5.PersonsCoverageID
						AND (NYPC.CoverageEndDate IS NULL OR NYPC.CoverageEndDate > getdate())

					)
				ELSE 	
					(
						CASE	O5.OptOutFlag
							WHEN '1' THEN 'OptOut'
							ELSE	''
						END	
					)
		END AS splifeOptOut,	
		CASE	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR5.ProductsID AND PPC.eeApprovalFlagID = 2) 
				THEN	 'Pending'
				ELSE 	''
		END AS splifePending,
		CASE WHEN P.PersonsID IN (SELECT PersonsID FROM PendingPersCoverage PPC  WHERE PPC.ProductsID = PR5.ProductsID) 
			THEN
				(SELECT
					CASE	PPC.TaxFlag
						WHEN	'1' THEN PPC.PayPeriodCostPre
						ELSE PPC.PayPeriodCostPost
					END
				FROM 		PendingPersCoverage PPC 
				WHERE 	PPC.PersonsCoverageID = PC5.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())

				)
			ELSE
				(CASE	PC5.TaxFlag
					WHEN	'1' THEN PC5.PayPeriodCostPre
					ELSE PC5.PayPeriodCostPost
				END
				)
		END AS [splifeppp],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PC6.ProductsID ) 
				THEN 
					(
						SELECT 	CASE Options.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE Options.OptionName
							END
						FROM 		PendingPersCoverage 
								INNER JOIN Options ON Options.OptionsID = PendingPersCoverage.OptionsID
						WHERE 	PersonsCoverageID = PC6.PersonsCoverageID
							AND (CoverageEndDate IS NULL OR CoverageEndDate > getdate())
					)
				ELSE			
					(
						SELECT	CASE Options.OptionName  
							   WHEN 'OptOut' THEN '0'
							   ELSE Options.OptionName
							END
						FROM		Options
						WHERE	OptionsID = PC6.OptionsID
								AND Options.EmployersID = PC6.EmployersID
					)
		END	AS  [chlifeamt],

		CASE WHEN P.PersonsID IN (SELECT PersonsID FROM PendingPersCoverage PPC  WHERE PPC.ProductsID = PR6.ProductsID) 
			THEN
				(SELECT 
					CASE	PPC.TaxFlag
						WHEN	'1' THEN PPC.PayPeriodCostPre
						ELSE PPC.PayPeriodCostPost
					END
				FROM 		PendingPersCoverage PPC 
				WHERE 	PPC.PersonsCoverageID = PC6.PersonsCoverageID
					AND (PPC.CoverageEndDate IS NULL OR PPC.CoverageEndDate > getdate())
				)
			ELSE
				(CASE	PC6.TaxFlag
					WHEN	'1' THEN PC6.PayPeriodCostPre
					ELSE PC6.PayPeriodCostPost
				END
				)
		END AS [chlifeppp],
		CASE 	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR6.ProductsID ) 
				THEN
					(SELECT 	
						CASE	OptOutFlag
							WHEN '1' THEN 'OptOut'
							ELSE	''
						END	
					FROM		Options NYO
							INNER JOIN PendingPersCoverage NYPC ON NYPC.OptionsID = NYO.OptionsID
					WHERE
							NYPC.PersonsCoverageID = PC6.PersonsCoverageID
							AND (NYPC.CoverageEndDate IS NULL OR NYPC.CoverageEndDate > getdate())

					)
				ELSE 	
					(
						CASE	O6.OptOutFlag
							WHEN '1' THEN 'OptOut'
							ELSE	''
						END	
					)
		END AS chlifeOptOut,
		CASE	
			WHEN P.PersonsID IN  (SELECT PersonsID FROM PendingPersCoverage PPC WHERE PPC.ProductsID = PR6.ProductsID AND PPC.eeApprovalFlagID = 2) 
				THEN 	'Pending'
				ELSE 	''
		END AS chlifePending
			
FROM		
		Persons P
		INNER JOIN EmpLocationAdmin EA ON EA.EmployersLocationID = P.EmployersLocationID
		LEFT JOIN 	(
					PersonCoverage PC1 
					INNER JOIN Products PR1 ON PC1.ProductsID = PR1.ProductsID AND (PC1.CoverageEndDate Is NULL OR PC1.CoverageEndDate > getdate())
						AND PR1.EmployerKey = 1 -- Medical/Dental/Vision
						INNER JOIN Options O1  ON O1.OptionsID = PC1.OptionsID
					LEFT JOIN OptionsCoverageLevels OC ON OC.eeCoverageLevelsID = PC1.eeCoverageLevelsID
						AND O1.OptionsID = OC.OptionsID
				)	
					ON PC1.PersonsID = P.PersonsID							
		LEFT JOIN 	(
					PersonCoverage PC2 
					INNER JOIN Products PR2 ON PC2.ProductsID = PR2.ProductsID AND (PC2.CoverageEndDate Is NULL OR PC2.CoverageEndDate > getdate())
						AND PR2.EmployerKey  = 19 -- Healthcare Spending Account
					INNER JOIN Options O2  ON O2.OptionsID = PC2.OptionsID
				)	
					ON PC2.PersonsID = P.PersonsID	

		LEFT JOIN 	(
					PersonCoverage PC3 
					INNER JOIN Products PR3 ON PC3.ProductsID = PR3.ProductsID AND (PC3.CoverageEndDate Is NULL OR PC3.CoverageEndDate > getdate())
						AND PR3.EmployerKey = 20 -- Dependentcare Spending Account
					INNER JOIN Options O3  ON O3.OptionsID = PC3.OptionsID
				)	
					ON PC3.PersonsID = P.PersonsID	
		LEFT JOIN 	(
					PersonCoverage PC4 
					INNER JOIN Products PR4 ON PC4.ProductsID = PR4.ProductsID AND (PC4.CoverageEndDate Is NULL OR PC4.CoverageEndDate > getdate())
						AND PR4.EmployerKey = 14 -- Employee voluntary life
					INNER JOIN Options O4  ON O4.OptionsID = PC4.OptionsID
				)	
					ON PC4.PersonsID = P.PersonsID	
		LEFT JOIN 	(
					PersonCoverage PC5 
					INNER JOIN Products PR5 ON PC5.ProductsID = PR5.ProductsID AND (PC5.CoverageEndDate Is NULL OR PC5.CoverageEndDate > getdate())
						AND PR5.EmployerKey = 16 -- Spouse voluntary life
					INNER JOIN Options O5  ON O5.OptionsID = PC5.OptionsID
				)	
					ON PC5.PersonsID = P.PersonsID	
		LEFT JOIN 	(
					PersonCoverage PC6 
					INNER JOIN Products PR6 ON PC6.ProductsID = PR6.ProductsID AND (PC6.CoverageEndDate Is NULL OR PC6.CoverageEndDate > getdate())
						AND PR6.EmployerKey = 18 -- Child voluntary life
					INNER JOIN Options O6  ON O6.OptionsID = PC6.OptionsID
				)	
					ON PC6.PersonsID = P.PersonsID	
WHERE
		EA.AdministrationID = @AdminID
		AND P.EmployersLocationID = @LocationID
		AND P.EmployersID = @EmployersID
		AND (P.TerminationDate IS NULL OR P.TerminationDate > getdate())
		AND (	EXISTS
				(
					SELECT 	*
					FROM		PersonCoverage NPC
							INNER JOIN Products NYP ON NPC.ProductsID = NYP.ProductsID
					WHERE	PersonsID = P.PersonsID
							AND 	NYP.EmployerKey IN ('1','19','20','14','16','18')
							AND	(NPC.CoverageEndDate IS NULL OR NPC.CoverageEndDate > getdate())	
				) 
			OR
			EXISTS
				(
					SELECT 	*
					FROM		PendingPersCoverage NPC
							INNER JOIN Products NYP ON NPC.ProductsID = NYP.ProductsID
					WHERE	PersonsID = P.PersonsID
							AND 	NYP.EmployerKey IN ('1','19','20','14','16','18')
							AND	(NPC.CoverageEndDate IS NULL OR NPC.CoverageEndDate > getdate())
				) 
		         )	-- The Person Should have atleast one coverage either current or pending


END

SELECT * FROM #TEMP

DROP TABLE #TEMP

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
