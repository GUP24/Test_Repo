declare @SSN 		varchar(11)
declare @intPersonsID	int, @intShowHistoryTables int
--select ssn, EmployerKey, * from persons where lastname = 'Kanarick'
--select ssn, EmployerKey, * from persons where firstname = 'Anil' and employersid = 18
--select ssn, * from persons where personsid = 2399
--select * from administration where logonid = 111
--select * from Persons where logonid = 111
--select * from eeevents

set	@intShowHistoryTables = 1
select @SSN = LTrim(RTrim('  155-46-9649  ')) 
if len(@SSN) = 9
	SET @SSN = Substring(@SSN,1,3) + '-' + Substring(@SSN,4,2) + '-' + Substring(@SSN,6,4)

SELECT	@intPersonsID = PersonsID FROM Persons WHERE SSN = @SSN

PRINT '***************************************************************************'
PRINT '************ THE FABULOUS QUERY !!!!!!!! **********************************'
PRINT '***************************************************************************'
PRINT ''
PRINT '******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************'
select 	P.*, '|||', POV.*, '|||', POD.*, '|||', POS.*, '|||', PIV.*
from 	Persons P
	INNER JOIN PersonOrgValue POV ON P.PersonsID = POV.PersonsID
	INNER JOIN PersonOrgDateValue POD ON P.PersonsID = POD.PersonsID
	INNER JOIN PersonSalaryValue POS ON P.PersonsID = POS.PersonsID
	INNER JOIN PersonInfoValue PIV ON P.PersonsID = PIV.PersonsID
where 	ssn = @SSN order by P.datachangedate desc
print ''

PRINT '******************** Org Field Records ********************  ******************** Org Field Records ********************  ******************** Org Field Records ********************  ******************** Org Field Records ********************  ******************** Org Field Records ********************  ******************** Org Field Records ********************  ******************** Org Field Records ********************  '
select 	CAST('(' + O1.EmployerKey + ') ' + CAST(OrgField1ID as varchar) as varchar) as OrgField1,
	CAST('(' + O2.EmployerKey + ') ' + CAST(OrgField2ID as varchar) as varchar) as OrgField2,
	CAST('(' + O3.EmployerKey + ') ' + CAST(OrgField3ID as varchar) as varchar) as OrgField3,
	CAST('(' + O4.EmployerKey + ') ' + CAST(OrgField4ID as varchar) as varchar) as OrgField4,
	CAST('(' + O5.EmployerKey + ') ' + CAST(OrgField5ID as varchar) as varchar) as OrgField5,
	CAST('(' + O6.EmployerKey + ') ' + CAST(OrgField6ID as varchar) as varchar) as OrgField6,
	CAST('(' + O7.EmployerKey + ') ' + CAST(OrgField7ID as varchar) as varchar) as OrgField7,
	CAST('(' + O8.EmployerKey + ') ' + CAST(OrgField8ID as varchar) as varchar) as OrgField8,
	CAST('(' + O9.EmployerKey + ') ' + CAST(OrgField9ID as varchar) as varchar) as OrgField9,
	POV.DataChangeDate
from 	PersonOrgValue POV 
	LEFT JOIN OrgFieldsValues O1 ON POV.OrgField1ID = O1.OrgFieldID
	LEFT JOIN OrgFieldsValues O2 ON POV.OrgField2ID = O2.OrgFieldID
	LEFT JOIN OrgFieldsValues O3 ON POV.OrgField3ID = O3.OrgFieldID
	LEFT JOIN OrgFieldsValues O4 ON POV.OrgField4ID = O4.OrgFieldID
	LEFT JOIN OrgFieldsValues O5 ON POV.OrgField5ID = O5.OrgFieldID
	LEFT JOIN OrgFieldsValues O6 ON POV.OrgField6ID = O6.OrgFieldID
	LEFT JOIN OrgFieldsValues O7 ON POV.OrgField7ID = O7.OrgFieldID
	LEFT JOIN OrgFieldsValues O8 ON POV.OrgField8ID = O8.OrgFieldID
	LEFT JOIN OrgFieldsValues O9 ON POV.OrgField9ID = O9.OrgFieldID
where 	PersonsID = @intPersonsID order by POV.datachangedate desc
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  '
	select 	P.*
	from 	PersonsHistory P
	WHERE	P.PersonsID = @intPersonsID
	order by P.historydatachangedate desc, P.updatenumber desc
	print ''
	PRINT '******************** Persons Org Field HISTORY Record ********************  ******************** Persons Org Field HISTORY Record ********************  ******************** Persons Org Field HISTORY Record ********************  ******************** Persons Org Field HISTORY Record ********************  ******************** Persons Org Field HISTORY Record ********************  ******************** Persons Org Field HISTORY Record ********************  '
	select 	POV.*
	from 	PersonOrgValueHistory POV 
	WHERE	POV.PersonsID = @intPersonsID
	order by POV.historydatachangedate desc, POV.updatenumber desc
	print ''
	PRINT '******************** Persons Org Date HISTORY Record ********************  ******************** Persons Org Date HISTORY Record ********************  ******************** Persons Org Date HISTORY Record ********************  ******************** Persons Org Date HISTORY Record ********************  ******************** Persons Org Date HISTORY Record ********************  ******************** Persons Org Date HISTORY Record ********************  '
	select 	POD.*
	from 	PersonOrgDateValueHistory POD 
	WHERE	POD.PersonsID = @intPersonsID
	order by POD.historydatachangedate desc, POD.updatenumber desc
	print ''
	PRINT '******************** Persons Salary HISTORY Record ********************  ******************** Persons Salary HISTORY Record ********************  ******************** Persons Salary HISTORY Record ********************  ******************** Persons Salary HISTORY Record ********************  ******************** Persons Salary HISTORY Record ********************  ******************** Persons Salary HISTORY Record ********************  '
	select 	POS.*
	from 	PersonSalaryValueHistory POS 
	WHERE	POS.PersonsID = @intPersonsID
	order by POS.historydatachangedate desc, POS.updatenumber desc
	print ''
	PRINT '******************** Persons Info Value HISTORY Record ********************  ******************** Persons Info Value HISTORY Record ********************  ******************** Persons Info Value HISTORY Record ********************  ******************** Persons Info Value HISTORY Record ********************  ******************** Persons Info Value HISTORY Record ********************  ******************** Persons Info Value HISTORY Record ********************  '
	select 	PIV.*
	from 	PersonInfoValueHistory PIV
	WHERE	PIV.PersonsID = @intPersonsID
	order by PIV.historydatachangedate desc, PIV.updatenumber desc
	print ''
	END

PRINT '******************** Persons Dependent COBRA Coverage Record ********************  ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** '
select 	* 
from 	PersonDependentCobraCoverage z where personsid = @intPersonsID
	 order by ProductsID, datachangedate desc
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Persons Dependent COBRA Coverage Record ********************  ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** ******************** Persons Dependent COBRA Coverage Record ******************** '
	select 	* 
	from 	PersonDependentCobraCoverageHistory z where personsid = @intPersonsID
		 order by ProductsID, Historydatachangedate desc, UpdateNumber DESC
	print ''
	END
	
PRINT '******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************'
select PersonsCoverageID, (Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	* from consolidatedpercoverage z where personsid in (Select PersonsID from Persons where SSN = @SSN)
	 order by productname, datachangedate desc
print ''

PRINT '******************** APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************  ******************* APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************'
select 	PersonsCoverageID, 
	(Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	appPersonCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  '
	select 	PersonsCoverageID, 
		(Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
		(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	appPersonCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc, updatenumber desc
	print ''
	END


PRINT '******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  '
select 	PersonsCoverageID, 
	(Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	PendingPersCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************    '
	select 	PersonsCoverageID, 
		(Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
		(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	PendingPersCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc, updatenumber desc
	print ''
	END

PRINT '******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************'
select 	PersonsCoverageID, 
	(Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	PersonCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  '
	select 	PersonsCoverageID, 
		(Select '(' + EmployerKey + ') ' + ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
		(Select '(' + EmployerKey + ') ' + OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	PersonCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc, updatenumber desc
	print ''
	END

PRINT '******************** NEXT YEAR Persons Coverage Record ********************  ******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************'
select 	PersonsCoverageID, 
	(Select '(' + EmployerKey + ') ' + ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
	(Select '(' + EmployerKey + ') ' + OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	NextYearPersonCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** NEXT YEAR Persons Coverage Record History ********************  ******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************'
	select 	PersonsCoverageID, 
		(Select '(' + EmployerKey + ') ' + ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
		(Select '(' + EmployerKey + ') ' + OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	NextYearPersonCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc
	print ''
	END

PRINT '******************** NEXT YEAR Salaries ********************  ******************** NEXT YEAR Salaries ********************  ******************** NEXT YEAR Salaries ********************  ******************** NEXT YEAR Salaries ********************  ******************** NEXT YEAR Salaries ********************  ******************** NEXT YEAR Salaries ********************  ******************** NEXT YEAR Salaries ********************  '
select 	z.* 
from 	NextYearSalaries z 
where 	personsid = @intPersonsID
order 	by datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** NEXT YEAR Salaries Record History ********************  ******************** NEXT YEAR Salaries Record History ********************  ******************** NEXT YEAR Salaries Record History ********************  ******************** NEXT YEAR Salaries Record History ********************  ******************** NEXT YEAR Salaries Record History ********************  ******************** NEXT YEAR Salaries Record History ********************  ******************** NEXT YEAR Salaries Record History ********************  '
	select 	z.* 
	from 	NextYearSalariesHistory z 
	where 	personsid = @intPersonsID
	order 	by historydatachangedate desc
	print ''
	END

PRINT '******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  '
select 	PersonsCoverageID, 
	(Select '(' + EmployerKey + ') ' + ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
	(Select '(' + EmployerKey + ') ' + OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	NextYearPendingPersCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  '
	select 	PersonsCoverageID, 
		(Select '(' + EmployerKey + ') ' + ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
		(Select '(' + EmployerKey + ') ' + OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	NextYearPendingPersCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc
	print ''
	END

PRINT '******************** Dependents Record ********************   ******************** Dependents Record ********************   ******************** Dependents Record ********************   ******************** Dependents Record ********************   ******************** Dependents Record ********************   ******************** Dependents Record ********************'
select 	* 
from 	dependents 
where 	personsid = @intPersonsID
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Dependents HISTORY Record ********************   ******************** Dependents HISTORY Record ********************   ******************** Dependents HISTORY Record ********************   ******************** Dependents HISTORY Record ********************   ******************** Dependents HISTORY Record ********************   '
	select 	* 
	from 	dependentshistory 
	where 	personsid = @intPersonsID
	ORDER 	BY DependentsID, historyDataChangeDate DESC
	print ''
	END

PRINT '******************** Consolidated-Dependents Coverage Record ********************   ******************** Consolidated-Dependents Coverage Record ********************   ******************** Consolidated-Dependents Coverage Record ********************   ******************** Consolidated-Dependents Coverage Record ********************' 
select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
	z.* 
from 	ConsolidatedDepcoverage Z 
	inner join Dependents A ON A.DependentsID = Z.DependentsID
where 	PersonsID = @intPersonsID
order 	by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
print ''

PRINT '******************** App-Dependents Coverage Record ********************   ******************* App-Dependents Coverage Record ********************   ******************** App-Dependents Coverage Record ********************   ******************** App-Dependents Coverage Record ********************   ******************** App-Dependents Coverage Record ********************'
select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
	Z.* 
from 	AppDependentcoverage Z 
	inner join Dependents A ON A.DependentsID = Z.DependentsID
where 	A.PersonsId = @intPersonsID
order 	by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** App-Dependents HISTORY Coverage Record ********************   ******************** App-Dependents HISTORY Coverage Record ********************   ******************** App-Dependents HISTORY Coverage Record ********************   ******************** App-Dependents HISTORY Coverage Record ********************   ******************** App-Dependents HISTORY Coverage Record ********************   '
	select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
		Z.* 
	from 	AppDependentcoveragehistory Z 
		inner join Dependents A ON A.DependentsID = Z.DependentsID
	where 	A.PersonsID = @intPersonsID
	order 	by Z.PersonsCoverageID, z.DependentsID, Z.historydatachangedate desc
	print ''
	END

PRINT '******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************'
select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
	z.* 
from 	DependentCoverage Z 
	inner join Dependents A ON A.DependentsID = Z.DependentsID
where 	A.PersonsID = @intPersonsID
order 	by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Dependents Coverage HISTORY Record ********************   ******************** Dependents Coverage HISTORY Record ********************   ******************** Dependents Coverage HISTORY Record ********************   ******************** Dependents Coverage HISTORY Record ********************   ******************** Dependents Coverage HISTORY Record ********************   '
	select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
		z.* 
	from 	DependentCoverageHistory Z 
		inner join Dependents A ON A.DependentsID = Z.DependentsID
	where 	A.PersonsID = @intPersonsID
	order 	by Z.PersonsCoverageID, z.DependentsID, Z.historydatachangedate desc
	print ''
	END

PRINT '******************** NEXT YEAR Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************   ******************** Dependents Coverage Record ********************'
select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
	z.* 
from 	NextYearDependentCoverage Z 
	inner join Dependents A ON A.DependentsID = Z.DependentsID
where 	A.PersonsID = @intPersonsID
order 	by Z.PersonsCoverageID, z.DependentsID, Z.datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** NEXT YEAR Dependents Coverage HISTORY Record ********************   ******************** NEXT YEAR Dependents Coverage HISTORY Record ********************   ******************** NEXT YEAR Dependents Coverage HISTORY Record ********************   ******************** NEXT YEAR Dependents Coverage HISTORY Record ********************   ******************** NEXT YEAR Dependents Coverage HISTORY Record ********************   ******************** NEXT YEAR Dependents Coverage HISTORY Record ********************   '
	select 	(Select a.FirstName from Dependents a where a.dependentsID = z.dependentsID) as DepFirstName, 
		z.* 
	from 	NextYearDependentCoverageHistory Z 
		inner join Dependents A ON A.DependentsID = Z.DependentsID
	where 	A.PersonsID = @intPersonsID
	order 	by Z.PersonsCoverageID, z.DependentsID, Z.historydatachangedate desc
	print ''
	END

