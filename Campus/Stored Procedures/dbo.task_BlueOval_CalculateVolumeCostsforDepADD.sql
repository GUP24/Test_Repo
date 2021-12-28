if exists (SELECT * FROM sysobjects WHERE id = object_id(N'[dbo].[task_BlueOval_CalculateVolumeCostsforDepADD]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[task_BlueOval_CalculateVolumeCostsforDepADD]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE Procedure dbo.task_BlueOval_CalculateVolumeCostsforDepADD

AS

/******************************************************************
Purpose :   This will calculate volume and cost for the Dependent AD&D product for Blue Oval companies

Modification History
	3/7/2002	created
	4/17/2002	kbeke	Spec change. Child percentage is the same whether there is 1 child or n children
        5/3/2002    kbeke    v40 	
        6/7/2002    kbeke    Baff codes changed for Dependent AD&D product
        8/6/2002    kbeke    updating as per spec changes made on 7/30 & 8/6 (v1.1 & v1.2)

        08/26/2002    kbeke    v4.5
        04/03/2003    kbeke    v5.0
	05/19/2005    Carlis   v6.6 - Rewrote for new CampusTask process		
*******************************************************************/

SET NOCOUNT ON

-- Begin variable declaration section
DECLARE @tblFBO Table(
	TableKey int,
	PersonsID int,
	RecordKeyID int,
	eeCoverageLevelsID int,
	MaximumVolume decimal(18,8),
	RoundingVolumeRuleID int,
	RoundingCostRuleID int,
	TaxBasis int,
	VoluntaryProductsID int,
	VoluntaryVolume decimal(18,8))
-- End variable declaration section

INSERT INTO @tblFBO
SELECT 	1,pc.PersonsID, pc.PersonsCoverageID, pc.eeCoverageLevelsID, p.MaximumVolume, p.RoundingVolumeRuleID,
	p.RoundingCostRuleID, p.TaxBasis, p2.ProductsID, pc2.Volume
FROM 	PersonCoverage pc 
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	INNER JOIN PersonCoverage pc2 on pc.PersonsID = pc2.PersonsID
    	INNER JOIN Products p on pc.ProductsID = p.ProductsID
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	INNER JOIN Products p2 ON pc2.ProductsID = p2.ProductsID
WHERE 	p.EmployerKey = '11' 
	and o.EmployerKey = '1'
	and p2.EmployerKey = '8'
	and e.GroupEmployerID = 5
	and ((((p.TaxBasis in (0, 2)) and ((pc.PayPeriodCostPost = 0 or pc.PayPeriodCostPost is null) or (pc.Volume = 0 or pc.Volume is null)))
          	or ((p.TaxBasis in (1)) and ((pc.PayPeriodCostPre = 0 or pc.PayPeriodCostPre is null) or (pc.Volume = 0 or pc.Volume is null))))
    		or (Datediff (day, pc2.DataChangeDate, getdate()) between 0 and 1))

INSERT INTO @tblFBO
SELECT 	2,pc.PersonsID, pc.AppPersonRecordID, pc.eeCoverageLevelsID, p.MaximumVolume, p.RoundingVolumeRuleID,
	p.RoundingCostRuleID, p.TaxBasis, p2.ProductsID, pc2.Volume
FROM 	AppPersonCoverage pc 
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	INNER JOIN AppPersonCoverage pc2 on pc.PersonsID = pc2.PersonsID
    	INNER JOIN Products p on pc.ProductsID = p.ProductsID
	INNER JOIN Options o ON pc.OptionsID = o.OptionsID
	INNER JOIN Products p2 ON pc2.ProductsID = p2.ProductsID
WHERE 	p.EmployerKey = '11' 
	and o.EmployerKey = '1'
	and p2.EmployerKey = '8'
	and e.GroupEmployerID = 5
	and ((((p.TaxBasis in (0, 2)) and ((pc.PayPeriodCostPost = 0 or pc.PayPeriodCostPost is null) or (pc.Volume = 0 or pc.Volume is null)))
          	or ((p.TaxBasis in (1)) and ((pc.PayPeriodCostPre = 0 or pc.PayPeriodCostPre is null) or (pc.Volume = 0 or pc.Volume is null))))
    		or (Datediff (day, pc2.DataChangeDate, getdate()) between 0 and 1))

INSERT INTO @tblFBO
SELECT 	4,pc.PersonsID, pc.PersonsCoverageID, pc.eeCoverageLevelsID, p.MaximumVolume, p.RoundingVolumeRuleID,
	p.RoundingCostRuleID, p.TaxBasis, p2.ProductsID, pc2.Volume
FROM 	NextYearPersonCoverage pc 
	INNER JOIN Employers e ON pc.EmployersID = e.EmployersID
	INNER JOIN NextYearPersonCoverage pc2 on pc.PersonsID = pc2.PersonsID
    	INNER JOIN NextYearProducts p on pc.ProductsID = p.ProductsID
	INNER JOIN NextYearOptions o ON pc.OptionsID = o.OptionsID
	INNER JOIN NextYearProducts p2 ON pc2.ProductsID = p2.ProductsID
	INNER JOIN Persons per ON pc.PersonsID = per.PersonsID
    	INNER JOIN OESchedules s on p.EmployersID = s.EmployersID 
		and per.EmployersLocationID = s.EmployersLocationID 
		and per.eeClassID = s.eeClassID
    	INNER JOIN OEScheduleProducts sp on s.OESchedulesID = sp.OESchedulesID
WHERE 	p.EmployerKey = '9' 
	and o.EmployerKey = '1'
	and p2.EmployerKey = '8'
	and e.GroupEmployerID = 5
	and datediff(day, s.BeginDate, p.ProductPlanStartDate) >= 0  	-- s.BeginDate before ProductPlanStartDate
	and datediff(day, getdate(), p.ProductPlanStartDate) >= 0    	-- today before ProductPlanStartDate
	and datediff(day, s.BeginDate, getdate() ) >= 0    		-- BeginDate before today
	and ((((p.TaxBasis in (0, 2)) and ((pc.PayPeriodCostPost = 0 or pc.PayPeriodCostPost is null) or (pc.Volume = 0 or pc.Volume is null)))
          	or ((p.TaxBasis in (1)) and ((pc.PayPeriodCostPre = 0 or pc.PayPeriodCostPre is null) or (pc.Volume = 0 or pc.Volume is null))))
    		or (Datediff (day, pc2.DataChangeDate, getdate()) between 0 and 1))

SELECT 	TableKey, PersonsID, RecordKeyID, eeCoverageLevelsID, MaximumVolume,
	RoundingVolumeRuleID, RoundingCostRuleID, TaxBasis, VoluntaryProductsID, VoluntaryVolume
FROM	@tblFBO

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
