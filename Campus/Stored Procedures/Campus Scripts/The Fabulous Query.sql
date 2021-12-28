declare @SSN 		varchar(11)
declare @intPersonsID	int, @intShowHistoryTables int
--select ssn, EmployerKey, * from persons where lastname = 'jones' 
--select ssn, EmployerKey, * from persons where firstname = 'john' and employersid = 1
--select ssn, * from persons where personsid = 111111
--select * from administration where logonid = 111
--select * from Persons where logonid = 111
--select * from eeevents

set	@intShowHistoryTables = 1
select @SSN = LTrim(RTrim('  111-11-1111  ')) 
if len(@SSN) = 9
	SET @SSN = Substring(@SSN,1,3) + '-' + Substring(@SSN,4,2) + '-' + Substring(@SSN,6,4)

SELECT	@intPersonsID = PersonsID FROM Persons WHERE SSN = @SSN

PRINT '***************************************************************************'
PRINT '************ THE FABULOUS QUERY !!!!!!!! **********************************'
PRINT '***************************************************************************'
PRINT ''
PRINT '******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************  ******************** Persons Record ********************'
select * from persons where ssn = @SSN order by datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  ******************** Persons HISTORY Record ********************  '
	select * from personsHistory where ssn = @SSN order by historydatachangedate desc, updatenumber desc
	print ''
	END

PRINT '******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************  ******************** Consolidated Persons Coverage Record ********************'
select PersonsCoverageID, (Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	* from consolidatedpercoverage z where personsid in (Select PersonsID from Persons where SSN = @SSN)
	 order by productname, datachangedate desc
print ''

PRINT '******************** APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************  ******************* APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************  ******************** APP-Persons Coverage Record ********************'
select 	PersonsCoverageID, 
	(Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	appPersonCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  ******************** APP-Persons HISTORY Coverage Record ********************  '
	select 	PersonsCoverageID, 
		(Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
		(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	appPersonCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc, updatenumber desc
	print ''
	END


PRINT '******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  ******************** PENDING -Persons Coverage Record ********************  '
select 	PersonsCoverageID, 
	(Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	PendingPersCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************  ******************** PENDING -Persons HISTORY Coverage Record ********************    '
	select 	PersonsCoverageID, 
		(Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
		(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	PendingPersCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc
	print ''
	END

PRINT '******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************'
select 	PersonsCoverageID, 
	(Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
	(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	PersonCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  ******************** Persons Coverage HISTORY Record ********************  '
	select 	PersonsCoverageID, 
		(Select ProductName from Products a where ProductsID = z.ProductsID) as ProductName,
		(Select OptionName From Options a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	PersonCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc
	print ''
	END

PRINT '******************** NEXT YEAR Persons Coverage Record ********************  ******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************'
select 	PersonsCoverageID, 
	(Select ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
	(Select OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	NextYearPersonCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''


IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** NEXT YEAR Persons Coverage Record History ********************  ******************** Persons Coverage Record ********************  ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************   ******************** Persons Coverage Record ********************'
	select 	PersonsCoverageID, 
		(Select ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
		(Select OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
		z.* 
	from 	NextYearPersonCoverageHistory z 
	where 	personsid = @intPersonsID
	order 	by productname, historydatachangedate desc
	print ''
	END

PRINT '******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  ******************** NEXT YEAR PENDING Persons Coverage Record ********************  '
select 	PersonsCoverageID, 
	(Select ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
	(Select OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
	z.* 
from 	NextYearPendingPersCoverage z 
where 	personsid = @intPersonsID
order 	by productname, datachangedate desc
print ''

IF @intShowHistoryTables = 1
	BEGIN
	PRINT '******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  ******************** NEXT YEAR PENDING HISTORY Coverage Record ********************  '
	select 	PersonsCoverageID, 
		(Select ProductName from NextYearProducts a where ProductsID = z.ProductsID) as ProductName,
		(Select OptionName From NextYearOptions a Where OptionsID = z.OptionsID) as OptionsName, 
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

PRINT '******************** Beneficiary Coverage Percents Record ********************   ******************** Beneficiary Coverage Percents Record ********************   ******************** Beneficiary Coverage Percents Record ********************   ******************** Beneficiary Coverage Percents Record ********************   ******************** Beneficiary Coverage Percents Record ********************   ******************** Beneficiary Coverage Percents Record ********************   '
Select	CAST(Lastname + ', ' + FirstName as varchar) as [Name],
	ProductName,
	PROD.EmployerKey,
	BP.*
FROM	BeneficiaryCoveragePercents BP
	INNER JOIN Dependents D on BP.DependentsID = D.DependentsID
	INNER JOIN Products PROD ON PROD.ProductsID = BP.ProductsID
WHERE	D.PersonsID = @intPersonsID
UNION	
Select	CAST(Lastname + ', ' + FirstName as varchar) as [Name],
	ProductName,
	PROD.EmployerKey,
	BP.*
FROM	BeneficiaryCoveragePercents BP
	INNER JOIN Dependents D on BP.DependentsID = D.DependentsID
	INNER JOIN Products PROD ON PROD.ProductsID = BP.ProductsID
WHERE	D.PersonsID = @intPersonsID
ORDER 	BY BP.DependentsID, BP.ProductsID, BP.DataChangeDate DESC

PRINT '******************** NEXT YEAR Beneficiary Coverage Percents Record ********************   ******************** NEXT YEAR Beneficiary Coverage Percents Record ********************   ******************** NEXT YEAR Beneficiary Coverage Percents Record ********************   ******************** NEXT YEAR Beneficiary Coverage Percents Record ********************   ******************** NEXT YEAR Beneficiary Coverage Percents Record ********************   ******************** NEXT YEAR Beneficiary Coverage Percents Record ********************   '
Select	CAST(Lastname + ', ' + FirstName as varchar) as [Name],
	ProductName,
	PROD.EmployerKey,
	BP.*
FROM	NextYearBenCvgPer BP
	INNER JOIN Dependents D on BP.DependentsID = D.DependentsID
	INNER JOIN NextYearProducts PROD ON PROD.ProductsID = BP.ProductsID
WHERE	D.PersonsID = @intPersonsID
UNION	
Select	CAST(Lastname + ', ' + FirstName as varchar) as [Name],
	ProductName,
	PROD.EmployerKey,
	BP.*
FROM	NextYearBenCvgPer BP
	INNER JOIN Dependents D on BP.DependentsID = D.DependentsID
	INNER JOIN NextYearProducts PROD ON PROD.ProductsID = BP.ProductsID
WHERE	D.PersonsID = @intPersonsID
ORDER 	BY BP.DependentsID, BP.ProductsID, BP.DataChangeDate DESC

