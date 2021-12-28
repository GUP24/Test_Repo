/**
	*********COMMENT INFORMATION*******
	Creation Date 		:  9/15/2009
	Created By		:  Carlis Knight 
	Description		:  Next Year Payroll Data Extract 

	Modification Date	:  12/13/2010
	Modified By		:  Subhash
	Description		:  Update the query for EmployersID QC111247
**/

Create Procedure stage.DE_NextYearPayroll
	@employersID int,
	@locationID int,
	@adminID int

AS

SET NOCOUNT ON

If @locationID = 0
	BEGIN
		Select	SSN,p.EmployerKey,LastName,FirstName,Description as Status,
				l.Name as Location,ClassName as Class,productName as Benefit,OptionName,coverageName as CoverageLevel,
				volume as CoverageAmount,GoalAmount,payPeriodCostPre+payPeriodCostPost as PayPeriodCost,nbOfPayChecks,
				coverageChangeDate as CoverageEffectiveDate,CoverageEndDate,coverageCostChangeDate as CostChangeDate,
				assignmentDate,terminationAssignmentDate
		INTO	#NYPayroll
		From	nextYearPersonCoverage pc 
				INNER JOIN persons p ON pc.PersonsID = p.PersonsID
				INNER JOIN eePersonStatus ps on p.eePersonStatusID=ps.eePersonStatusID 
				INNER JOIN employersLocation l on p.employersLocationID=l.employersLocationID 
				INNER JOIN classes c on p.eeClassID=c.eeClassID and p.employersID=c.employersID 
				INNER JOIN nextYearSalaries nys ON p.PersonsID = nys.PersonsID
				INNER JOIN  nextYearPayCycle pcy on nys.payCycleID=pcy.payCycleID
				INNER JOIN nextYearProducts pd on pc.productsID=pd.productsID 
				INNER JOIN nextYearOptions o on pc.optionsID=o.optionsID 
				LEFT OUTER JOIN nextYearOptionsCvgLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID and pc.employersID=ocl.employersID
					and pc.optionsID=ocl.optionsID 
				INNER JOIN employers e on pc.employersID=e.employersID 
				INNER JOIN empLocationAdmin ela ON ela.employersLocationID=l.employersLocationID 
		Where	administrationID = @adminID 
				and (terminationDate >= getDate() or terminationDate is null) 
				and (pc.coverageEndDate > pd.productPlanStartDate or pc.coverageEndDate is null) 
				and p.employersid = @employersid

		INSERT	INTO #NYPayroll
		Select	SSN,p.EmployerKey,LastName,FirstName,Description as Status,
				l.Name as Location,ClassName as Class,productName as Benefit,OptionName,coverageName as CoverageLevel,
				volume as CoverageAmount,GoalAmount,payPeriodCostPre+payPeriodCostPost as PayPeriodCost,nbOfPayChecks,
				coverageChangeDate as CoverageEffectiveDate,CoverageEndDate,coverageCostChangeDate as CostChangeDate,
				assignmentDate,terminationAssignmentDate
		From	nextYearPendingPersCoverage pc 
				INNER JOIN persons p ON pc.PersonsID = p.PersonsID
				INNER JOIN eePersonStatus ps on p.eePersonStatusID=ps.eePersonStatusID 
				INNER JOIN employersLocation l on p.employersLocationID=l.employersLocationID 
				INNER JOIN classes c on p.eeClassID=c.eeClassID and p.employersID=c.employersID 
				INNER JOIN nextYearSalaries nys ON p.PersonsID = nys.PersonsID
				INNER JOIN  nextYearPayCycle pcy on nys.payCycleID=pcy.payCycleID
				INNER JOIN nextYearProducts pd on pc.productsID=pd.productsID 
				INNER JOIN nextYearOptions o on pc.optionsID=o.optionsID 
				LEFT OUTER JOIN nextYearOptionsCvgLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID and pc.employersID=ocl.employersID
					and pc.optionsID=ocl.optionsID 
				INNER JOIN employers e on pc.employersID=e.employersID 
				INNER JOIN empLocationAdmin ela ON ela.employersLocationID=l.employersLocationID 
		Where	administrationID = @adminID
				and (terminationDate >= getDate() or terminationDate is null) 
				and (pc.coverageEndDate > pd.productPlanStartDate or pc.coverageEndDate is null) 
				and eeApprovalFlagID = 1
				and p.employersid = @employersid

		SELECT * FROM #NYPayroll Order By location,SSN
	END
ELSE
	BEGIN
		Select	SSN,p.EmployerKey,LastName,FirstName,Description as Status,
				l.Name as Location,ClassName as Class,productName as Benefit,OptionName,coverageName as CoverageLevel,
				volume as CoverageAmount,GoalAmount,payPeriodCostPre+payPeriodCostPost as PayPeriodCost,nbOfPayChecks,
				coverageChangeDate as CoverageEffectiveDate,CoverageEndDate,coverageCostChangeDate as CostChangeDate,
				assignmentDate,terminationAssignmentDate
		INTO	#NYPayrollWithLoc
		From	nextYearPersonCoverage pc 
				INNER JOIN persons p ON pc.PersonsID = p.PersonsID
				INNER JOIN eePersonStatus ps on p.eePersonStatusID=ps.eePersonStatusID 
				INNER JOIN employersLocation l on p.employersLocationID=l.employersLocationID 
				INNER JOIN classes c on p.eeClassID=c.eeClassID and p.employersID=c.employersID 
				INNER JOIN nextYearSalaries nys ON p.PersonsID = nys.PersonsID
				INNER JOIN  nextYearPayCycle pcy on nys.payCycleID=pcy.payCycleID
				INNER JOIN nextYearProducts pd on pc.productsID=pd.productsID 
				INNER JOIN nextYearOptions o on pc.optionsID=o.optionsID 
				LEFT OUTER JOIN nextYearOptionsCvgLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID and pc.employersID=ocl.employersID
					and pc.optionsID=ocl.optionsID 
				INNER JOIN employers e on pc.employersID=e.employersID 
				INNER JOIN empLocationAdmin ela ON ela.employersLocationID=l.employersLocationID 
		Where	administrationID = @adminID 
				and (terminationDate >= getDate() or terminationDate is null) 
				and (pc.coverageEndDate > pd.productPlanStartDate or pc.coverageEndDate is null) 
				AND p.employersLocationID = @locationID
				and p.employersid = @employersid

		INSERT	INTO #NYPayrollWithLoc
		Select	SSN,p.EmployerKey,LastName,FirstName,Description as Status,
				l.Name as Location,ClassName as Class,productName as Benefit,OptionName,coverageName as CoverageLevel,
				volume as CoverageAmount,GoalAmount,payPeriodCostPre+payPeriodCostPost as PayPeriodCost,nbOfPayChecks,
				coverageChangeDate as CoverageEffectiveDate,CoverageEndDate,coverageCostChangeDate as CostChangeDate,
				assignmentDate,terminationAssignmentDate
		From	nextYearPendingPersCoverage pc 
				INNER JOIN persons p ON pc.PersonsID = p.PersonsID
				INNER JOIN eePersonStatus ps on p.eePersonStatusID=ps.eePersonStatusID 
				INNER JOIN employersLocation l on p.employersLocationID=l.employersLocationID 
				INNER JOIN classes c on p.eeClassID=c.eeClassID and p.employersID=c.employersID 
				INNER JOIN nextYearSalaries nys ON p.PersonsID = nys.PersonsID
				INNER JOIN  nextYearPayCycle pcy on nys.payCycleID=pcy.payCycleID
				INNER JOIN nextYearProducts pd on pc.productsID=pd.productsID 
				INNER JOIN nextYearOptions o on pc.optionsID=o.optionsID 
				LEFT OUTER JOIN nextYearOptionsCvgLevels ocl on pc.eeCoverageLevelsID=ocl.eeCoverageLevelsID and pc.employersID=ocl.employersID
					and pc.optionsID=ocl.optionsID 
				INNER JOIN employers e on pc.employersID=e.employersID 
				INNER JOIN empLocationAdmin ela ON ela.employersLocationID=l.employersLocationID 
		Where	administrationID = @adminID
				and (terminationDate >= getDate() or terminationDate is null) 
				and (pc.coverageEndDate > pd.productPlanStartDate or pc.coverageEndDate is null) 
				and eeApprovalFlagID = 1
				AND p.employersLocationID = @locationID
				and p.employersid = @employersid

		SELECT * FROM #NYPayrollWithLoc Order By location,SSN
	END


