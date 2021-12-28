
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		DE_AsOfDate
CAMPUS VERSION:	7.33726
DATE CREATED:	2/7/2006
AUTHOR: 	Yogesh Padgaokar
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
9/5/07		Subhash		TD 7335: Teminated EEs before the date should be exluded.
7/28/08		Subhash		QC# 8982: History data sorting changed.
1/13/09		Leland		QC# 9389: Modified to pull latest history record regardless of optout. 
							Then, exclude optout's when necessary
___________________________________________________________________________________________________
***************************************************************************************************/


CREATE PROCEDURE STAGE.DE_AsOfDate 
	@AsOfDate smalldatetime,
	@ProductsID int,
	@SSN varchar(11),
	@ShowOptOut int = 0,
	@AdminID int,
	@EmployersID int

AS

/*
Declare	@AsOfDate smalldatetime,
	@ProductsID int,
	@SSN varchar(11),
	@ShowOptOut int,
	@AdminID int,
	@EmployersID int

Set @AsOfDate = '1/1/2005'
Set @EmployersID = 24
Set @AdminID = 94
Set @ProductsID = 303
Set @ShowOptOut = 0
*/
Declare @Optionsid int, @eeCoverageLevelsID int, 
		@CoverageChangeDate smalldatetime,@PersonsID int
Declare	@CoverageEndDate smalldatetime, @AssignmentDate smalldatetime,@MonthlyPremium decimal(18,4),
		@MonthlyCostPre decimal(18,4), @MonthlyCostPost decimal(18,4), @EmployerCost decimal(18,4),
		@PayPeriodCostPre decimal(18,4),@PayPeriodCostPost decimal(18,4),@GoalAmount decimal(18,4),
		@Volume decimal(18,4)

Declare @MaxCount int,@j int
Declare @DateToUse varchar(50)
Begin
	SET NOCOUNT ON
	Set @DateToUse = @AsOfDate + ' 23:59:00'
	create table #CoverageHistoryReport
	(Personsid int, Productsid int, Optionsid int, eecoveragelevelsid int,CoverageChangeDate smalldatetime,
		CoverageEndDate smalldatetime, AssignmentDate smalldatetime,MonthlyPremium decimal(18,4),
		MonthlyCostPre decimal(18,4), MonthlyCostPost decimal(18,4), EmployerCost decimal(18,4),
		PayPeriodCostPre decimal(18,4),PayPeriodCostPost decimal(18,4),GoalAmount decimal(18,4),
		Volume decimal(18,4))

	Create table #tmp_TotalRecords(PersonsID int,ProductsID int,ProcessOrder int identity(1,1))

	Insert into #tmp_TotalRecords(PersonsID,ProductsID)
	Select Distinct pc.PersonsID,pc.ProductsID from
		PersonCoverageHistory pc
		INNER JOIN Persons p ON pc.PersonsID = p.PersonsID
		INNER JOIN EmpLocationAdmin el ON el.EmployersLocationID = p.EmployersLocationID
	Where 	pc.ProductsID = Case When (@ProductsID > 0) Then @ProductsID Else ProductsID End and
			pc.EmployersID  = @EmployersID and
			HistoryDataChangeDate <= @DateToUse and
			(CoverageEndDate > @AsOfDate OR CoverageEndDate is NULL) and
			el.AdministrationID = @AdminID and
			p.SSN = Case When (len(@SSN) > 0 and @SSN!='000-00-0000') then @SSN Else p.SSN End and
			(p.TerminationDate is NULL or p.TerminationDate > @AsOfDate)
		
	Select @MaxCount = count(*) from #tmp_TotalRecords
	Set @j = 1

	While @j <= @MaxCount
		Begin
			Select @ProductsID = ProductsID,@PersonsID = PersonsID from
			#tmp_TotalRecords Where ProcessOrder = @j

			insert into #CoverageHistoryReport (personsid, productsid, optionsid, eecoveragelevelsid,CoverageChangeDate,
								CoverageEndDate ,AssignmentDate ,MonthlyPremium,MonthlyCostPre,MonthlyCostPost,
								EmployerCost,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,Volume)
			select top 1 	@PersonsID,prd.ProductsID,o.optionsid,pc.eeCoverageLevelsID,CoverageChangeDate,CoverageEndDate,
					AssignmentDate,MonthlyPremium,MonthlyCostPre,MonthlyCostPost,((MonthlyPremium - MonthlyCostPre) - MonthlyCostPost),
					PayPeriodCostPre,PayPeriodCostPost,GoalAmount,Volume
			from personcoveragehistory pc
				inner join products prd on pc.productsid = prd.productsid
				inner join options o on pc.optionsid = o.optionsid
				left join optionscoveragelevels ocl on pc.eecoveragelevelsid = ocl.eeCoverageLevelsID and pc.optionsid = ocl.optionsid
			where 	pc.productsid = @ProductsID and 
				personsid = @PersonsID and 
				historydatachangedate <= @DateToUse and 
				(coverageenddate > @AsOfDate OR CoverageEndDate is NULL) and
				pc.OptionsID > 0 --and
				--o.OptOutFlag = Case When (@ShowOptOut = 0) then o.OptOutFlag Else 0 End
			Order By HistoryDataChangeDate Desc	, updatenumber desc			

			Set @j = @j + 1
		End
	drop table #tmp_TotalRecords

	select		p.SSN, 
				p.FirstName as [First Name], 
				p.LastName as [Last Name],
				convert(varchar(10),p.HireDate,101) as [Date of Hire], 
				prd.ProductName as Product, 
				o.OptionName as [OptionName], 
				ocl.CoverageName as Tier,
				convert(varchar(10),pc.CoverageChangeDate,101) as [Effective Date],
				convert(varchar(10),pc.CoverageEndDate,101) as [Coverage End Date],
				pc.AssignmentDate as [Actual Date of Enrollment],
				pc.MonthlyPremium as [Total Monthly Cost],
				pc.MonthlyCostPre as [EE Monthly Cost Pre-Tax],
				pc.MonthlyCostPost as [EE Monthly Cost Post-Tax],
				pc.EmployerCost as [Employer Cost],
				pc.PayPeriodCostPre as [Pay Period Cost Pre-Tax],
				pc.PayPeriodCostPost as [Pay Period Cost Post-Tax],
				pc.GoalAmount as [Goal Amount],
				pc.Volume as [Volume]
	from		persons p inner join #CoverageHistoryReport pc on p.personsid = pc.personsid
			inner join products prd on pc.productsid = prd.productsid
			inner join options o on pc.optionsid = o.optionsid
			left join optionscoveragelevels ocl on pc.eecoveragelevelsid = ocl.eeCoverageLevelsID and pc.optionsid = ocl.optionsid
	where		p.employersid = @EmployersID and (o.OptOutFlag = 0 or @ShowOptOut = 0)
	order by	p.lastname, p.firstname, prd.productname
	
	drop table #CoverageHistoryReport
End
GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
