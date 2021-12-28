IF EXISTS (SELECT  * FROM sysobjects WHERE ID = object_id(N'[dbo].[RPT_ICWADDEnrollments]') 
		AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
DROP PROCEDURE [dbo].[RPT_ICWADDEnrollments]
go

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		ICW AD&D Enrollment Report
CAMPUS VERSION:	5.0 
DATE CREATED:	[12/04/2003] 
AUTHOR: 	[Paul Philips]
DESCRIPTION:	Dispalys AD&D Enrollment information
		Sort by Location Name, Option Name, EE Last Name

		Selection criteria:
			Run for Selectable CurrentYear/NextYear
			Supplemental AD&D product
			Exclude the Waive (opt out) option
			Elections as of run date (effective date <= run date)
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
12/16/2003	P. Phillips	TTWEB's 5567, 5577.  Changed Current Year query (Period = 1) so 
				that CoverageChangeDate is less than or equal to report run date.
				Changed costs to be sum of PayPeriodCostPre and PayPeriodCostPost
				fields; one or the other should always be zero.
___________________________________________________________________________________________________
**************************************************************************************************/
CREATE PROCEDURE dbo.RPT_ICWADDEnrollments(@AsOfDate smalldatetime, @Period int, @AdminID int, @EmployersID int, @GroupID int)

as

IF @Period = 1
	BEGIN

	if (	(select	count(*)
		from	Persons p
			inner join Employers e on e.EmployersID = p.EmployersID
			inner join EmpLocationAdmin ela on ela.EmployersLocationID = p.EmployersLocationID
			inner join EmployersLocation el on el.EmployersLocationID = ela.EmployersLocationID
			inner join EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
			inner join PersonCoverage c on p.PersonsID = c.PersonsID
			inner join Products r on c.ProductsID = r.ProductsID 
			inner join Options o on c.OptionsID = o.OptionsID
			inner join reports s on s.ReportSpecificEmployerID = p.EmployersID
			inner join reportsdescriptions rd on rd.reportsid = s.reportsid
		where	p.EmployersID = @EmployersID
			and r.EmployersID = @EmployersID
			and ela.AdministrationID = @AdminID
			and r.EmployerKey = 8 and o.OptOutFlag = 0
			and c.CoverageChangeDate <= @AsOfDate
			and (c.CoverageEndDate is null or c.CoverageEndDate >= @AsOfDate)
			and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'CURRENT YEAR%') > 0
		and
		(select	count(*)
		from	Persons p 
			inner join Employers e on e.EmployersID = p.EmployersID
			inner join EmpLocationAdmin ela on ela.EmployersLocationID = p.EmployersLocationID
			inner join EmployersLocation el on el.EmployersLocationID = ela.EmployersLocationID
			inner join EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
			inner join AppPersonCoverage c on p.PersonsID = c.PersonsID
			inner join Products r on c.ProductsID = r.ProductsID
			inner join Options o on c.OptionsID = o.OptionsID
			inner join reports s on s.ReportSpecificEmployerID = p.EmployersID
			inner join reportsdescriptions rd on rd.reportsid = s.reportsid
		where	p.EmployersID = @EmployersID
			and r.EmployersID = @EmployersID
			and ela.AdministrationID = @AdminID
			and r.EmployerKey = 8 and o.OptOutFlag = 0
			and c.CoverageChangeDate <= @AsOfDate
			and c.eeApprovalFlagID = 1
			and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'CURRENT YEAR%') > 0)
		Begin
			select @AsOfDate as 'RunDate', el.Name as 'LocationName', o.OptionName, p.SSN, p.LastName, p.FirstName, p.HireDate, eps.PersonStatusName, c.Volume, c.PayPeriodCostPost + c.PayPeriodCostPre, 
				((c.PayPeriodCostPost + c.PayPeriodCostPre) * 2) as 'MonthlyPremium', c.CoverageChangeDate, c.CoverageEndDate, ReportPageTitle, e.Name
			from	Persons p 
				inner join Employers e on e.EmployersID = p.EmployersID
				inner join EmpLocationAdmin ela on ela.EmployersLocationID = p.EmployersLocationID
				inner join EmployersLocation el on el.EmployersLocationID = ela.EmployersLocationID
				inner join EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
				inner join PersonCoverage c on p.PersonsID = c.PersonsID
				inner join Products r on c.ProductsID = r.ProductsID 
				inner join Options o on c.OptionsID = o.OptionsID
				inner join reports s on s.ReportSpecificEmployerID = p.EmployersID
				inner join reportsdescriptions rd on rd.reportsid = s.reportsid
				where p.EmployersID = @EmployersID
				and r.EmployersID = @EmployersID
				and ela.AdministrationID = @AdminID
				and r.EmployerKey = 8 and o.OptOutFlag = 0
				and c.CoverageChangeDate <= @AsOfDate
				and (c.CoverageEndDate is null or c.CoverageEndDate >= @AsOfDate)
				and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'CURRENT YEAR%'
			UNION
			select	getdate() as 'RunDate', el.Name as 'LocationName', o.OptionName, p.SSN, p.LastName, p.FirstName, p.HireDate, eps.PersonStatusName, c.Volume, c.PayPeriodCostPost + c.PayPeriodCostPre, 
				((c.PayPeriodCostPre + c.PayPeriodCostPost) * 2) as 'MonthlyPremium', c.CoverageChangeDate, c.CoverageEndDate, ReportPageTitle, e.Name
			from	Persons p 
				inner join Employers e on e.EmployersID = p.EmployersID
				inner join EmpLocationAdmin ela on ela.EmployersLocationID = p.EmployersLocationID
				inner join EmployersLocation el on el.EmployersLocationID = ela.EmployersLocationID
				inner join EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
				inner join AppPersonCoverage c on p.PersonsID = c.PersonsID
				inner join Products r on c.ProductsID = r.ProductsID
				inner join Options o on c.OptionsID = o.OptionsID
				inner join reports s on s.ReportSpecificEmployerID = p.EmployersID
				inner join reportsdescriptions rd on rd.reportsid = s.reportsid
			where	p.EmployersID = @EmployersID
				and r.EmployersID = @EmployersID
				and ela.AdministrationID = @AdminID
				and r.EmployerKey = 8 and o.OptOutFlag = 0
				and c.CoverageChangeDate <= @AsOfDate
				and c.eeApprovalFlagID = 1
				and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'CURRENT YEAR%'
			order by el.Name, o.OptionName, p.LastName
		End
	else
		select	getdate() as 'RunDate', null [LocationName], null [OptionName], null [SSN], null [LastName], null [FirstName], null [HireDate], null [PersonStatusName], null [Volume], null, 
			null [MonthlyPremium], null [CoverageChangeDate], null [CoverageEndDate], ReportPageTitle, e.Name
		from	Employers e
			inner join reports s on s.ReportSpecificEmployerID = e.EmployersID
			inner join reportsdescriptions rd on rd.reportsid = s.reportsid
		where	e.employersid = @EmployersID
			and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'CURRENT YEAR%'
	END
ELSE
	BEGIN
		if (	(select	count(*)
			from	Persons p 
				inner join Employers e on e.EmployersID = p.EmployersID
				inner join EmployersLocation el on el.EmployersLocationID = p.EmployersLocationID
				inner join EmpLocationAdmin ela on ela.EmployersLocationID = el.EmployersLocationID
				inner join EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
				inner join NextYearPersonCoverage c on p.PersonsID = c.PersonsID
				inner join NextYearProducts r on c.ProductsID = r.ProductsID
				inner join NextYearOptions o on c.OptionsID = o.OptionsID
				inner join reports s on s.ReportSpecificEmployerID = p.EmployersID
				inner join reportsdescriptions rd on rd.reportsid = s.reportsid
			where	p.EmployersID = @EmployersID
				and r.EmployersID = @EmployersID
				and ela.AdministrationID = @AdminID
				and r.EmployerKey = 8 and o.OptOutFlag = 0
				and (c.CoverageEndDate >= r.ProductPlanStartDate or c.CoverageEndDate is NULL)
				and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'NEXT YEAR%') > 0)
		Begin

			select	getdate() as 'RunDate', el.Name as 'LocationName', o.OptionName, p.SSN, p.LastName, p.FirstName, p.HireDate, eps.PersonStatusName, c.Volume, c.PayPeriodCostPost + c.PayPeriodCostPre, 
				((c.PayPeriodCostPost + c.PayPeriodCostPre) * 2) as 'MonthlyPremium', c.CoverageChangeDate, c.CoverageEndDate, ReportPageTitle, e.Name
			from	Persons p 
				inner join Employers e on e.EmployersID = p.EmployersID
				inner join EmployersLocation el on el.EmployersLocationID = p.EmployersLocationID
				inner join EmpLocationAdmin ela on ela.EmployersLocationID = el.EmployersLocationID
				inner join EmployerPersonStatus eps on p.EmployersID = eps.EmployersID and p.eePersonStatusID = eps.eePersonStatusID
				inner join NextYearPersonCoverage c on p.PersonsID = c.PersonsID
				inner join NextYearProducts r on c.ProductsID = r.ProductsID
				inner join NextYearOptions o on c.OptionsID = o.OptionsID
				inner join reports s on s.ReportSpecificEmployerID = p.EmployersID
				inner join reportsdescriptions rd on rd.reportsid = s.reportsid
			where	p.EmployersID = @EmployersID
				and r.EmployersID = @EmployersID
				and ela.AdministrationID = @AdminID
				and r.EmployerKey = 8 and o.OptOutFlag = 0
				and (c.CoverageEndDate >= r.ProductPlanStartDate or c.CoverageEndDate is NULL)
				and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'NEXT YEAR%'
			order by el.Name, o.OptionName, p.LastName
		End
		else
			select	getdate() as 'RunDate', null [LocationName], null [OptionName], null [SSN], null [LastName], null [FirstName], null [HireDate], null [PersonStatusName], null [Volume], null, 
				null [MonthlyPremium], null [CoverageChangeDate], null [CoverageEndDate], ReportPageTitle, e.Name
			from	Employers e
				inner join reports s on s.ReportSpecificEmployerID = e.EmployersID
				inner join reportsdescriptions rd on rd.reportsid = s.reportsid
			where	e.employersid = @EmployersID
				and UPPER(s.reportfilename) like 'ICWADDENROLLMENT.RPT' and UPPER(s.reportname) like 'NEXT YEAR%'
	END
GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_ICWADDEnrollments]  TO [Campus_Reports]
GO

