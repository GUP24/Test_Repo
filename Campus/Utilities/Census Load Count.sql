SET NOCOUNT ON

DECLARE @intEmployersID as int
SET @intEmployersID = 131

DECLARE @intCampus50 as int
DECLARE @intCampus int
DECLARE @intAppCampus int
DECLARE @intDiff as int

DECLARE @varCount as varchar(25)
DECLARE @varCount2 as varchar(25)
DECLARE @varCount3 as varchar(25)
DECLARE @varDiff as varchar(25)

/****************************
	
	Persons
	
****************************/

select @intCampus50 = count(*) from persons50 where employersid = @intEmployersid
select  @intCampus = count(*) from persons p inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0

SELECT @intDiff = @intCampus50 - @intCampus

SET @varCount = cast(@intCampus50 as varchar)
SET @varCount2 = cast(@intCampus as varchar)
SET @varDiff = cast(@intDiff as varchar)

PRINT 'Persons50 = ' + @varCount
PRINT 'Persons = ' + @varCount2
PRINT '--------------'
PRINT 'Difference = ' + @varDiff

PRINT ''
PRINT ''

/****************************
	
	Person Coverage
	
****************************/


select @intCampus50 = count(*) from apppersoncoverage50 where employersid = @intEmployersid
select  @intAppCampus = count(*) from apppersoncoverage apc inner join persons p on p.personsid = apc.personsid 
inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0

select  @intCampus = count(*) from personcoverage apc inner join persons p on p.personsid = apc.personsid 
inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0



SELECT @intDiff = @intCampus50 - @intCampus - @intAppCampus

SET @intCampus = @intCampus + @intAppCampus

SET @varCount = cast(@intCampus50 as varchar)
SET @varCount2 = cast(@intAppCampus as varchar)
SET @varCount3 = cast(@intCampus as varchar)

SET @varDiff = cast(@intDiff as varchar)


PRINT 'AppPersonCoverage50 = ' + @varCount
PRINT 'AppPersonCoverage = ' + @varCount2
PRINT 'PersonCoverage = ' + @varCount3
PRINT '--------------'
PRINT 'Difference = ' + @varDiff


PRINT ''
PRINT ''

/****************************
	
	Deoendent Coverage
	
****************************/


select @intCampus50 = count(*) from appdependentcoverage50 where employersid = @intEmployersid

select  @intAppCampus = count(*) from appdependentcoverage adc 
inner join Dependents d on d.DependentsID = adc.DependentsID
inner join persons p on p.personsid = d.personsid 
inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0

select  @intCampus = count(*) from dependentcoverage dc 
inner join Dependents d on d.DependentsID = dc.DependentsID
inner join persons p on p.personsid = d.personsid 
inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0



SELECT @intDiff = @intCampus50 - @intCampus - @intAppCampus

SET @intCampus = @intCampus + @intAppCampus

SET @varCount = cast(@intCampus50 as varchar)
SET @varCount2 = cast(@intAppCampus as varchar)
SET @varCount3 = cast(@intCampus as varchar)

SET @varDiff = cast(@intDiff as varchar)


PRINT 'AppDependentCoverage50 = ' + @varCount
PRINT 'AppDependentCoverage = ' + @varCount2
PRINT 'DependentCoverage = ' + @varCount3
PRINT '--------------'
PRINT 'Difference = ' + @varDiff

PRINT ''
PRINT ''

/****************************
	
	Dependents
	
****************************/


select @intCampus50 = count(*) from dependents50 where employersid = @intEmployersid
select  @intCampus = count(*) from dependents d inner join persons p on p.personsid = d.personsid
 inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0

SELECT @intDiff = @intCampus50 - @intCampus

SET @varCount = cast(@intCampus50 as varchar)
SET @varCount2 = cast(@intCampus as varchar)
SET @varDiff = cast(@intDiff as varchar)

PRINT 'Dependents50 = ' + @varCount
PRINT 'Dependents = ' + @varCount2
PRINT '--------------'
PRINT 'Difference = ' + @varDiff

PRINT ''
PRINT ''

/****************************
	
	Beneficiary Coverage Percents
	
****************************/



select @intCampus50 = count(*) from beneficiarycoveragepercents50 where employersid = @intEmployersid
select  @intCampus = count(*) from beneficiarycoveragepercents b inner join persons p on p.personsid = b.personsid
 inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0

SELECT @intDiff = @intCampus50 - @intCampus

SET @varCount = cast(@intCampus50 as varchar)
SET @varCount2 = cast(@intCampus as varchar)
SET @varDiff = cast(@intDiff as varchar)

PRINT 'BeneficiaryCoveragePercents50 = ' + @varCount
PRINT 'BeneficiaryCoveragePercents = ' + @varCount2
PRINT '--------------'
PRINT 'Difference = ' + @varDiff

PRINT ''
PRINT ''


/****************************
	
	Logons
	
****************************/


select  @intCampus = count(*) from persons p inner join employerslocation el on p.employerslocationid = el.employerslocationid
where p.employersid = @intEmployersID and el.locationflag = 0

select @intAppCampus = count(*) from Campus_Inc..Logon L 
inner join Persons P ON P.logonid = L.LogonID
inner join employerslocation el on p.employerslocationid = el.employerslocationid
where P.employersid = @intEmployersID




SELECT @intDiff = @intCampus - @intAppCampus

SET @varCount = cast(@intCampus as varchar)
SET @varCount2 = cast(@intAppCampus as varchar)
SET @varDiff = cast(@intDiff as varchar)

PRINT 'Persons in Campus = ' + @varCount
PRINT 'Logons Created = ' + @varCount2
PRINT '--------------'
PRINT 'Difference = ' + @varDiff

PRINT ''
PRINT ''



SET NOCOUNT OFF


/****************************
	
	SSO Key updates (Production only)
	
****************************/


/*

begin transaction 

update L
set ClientUserKey = P.EmployerKey,
	ClientID = '117',
	FirstLogon = 0,
	AuditLogonID = -12
from Campus_Inc..Logon L
	inner join Persons P
		ON P.logonid = L.LogonID
where P.employersid = @intEmployersID

rollback
commit

*/

