truncate table PersonsHistory
truncate table DependentsHistory
truncate table emailRequests
GO
alter table Persons disable trigger Trg_Persons_Insert
alter table Persons disable trigger Trg_Persons_Update
alter table Persons disable trigger Trg_Persons_History
alter table Dependents disable trigger trg_Dependents_insert
alter table Dependents disable trigger trg_Dependents_update
alter table Dependents disable trigger trg_Dependents_history
GO 

update emailtemplates set ccrecipients = 'bogus@unumprovident.com' 
where ccrecipients != 'bogus@unumprovident.com' and  ccrecipients is not null

update emailtemplates set bccrecipients = 'bogus@unumprovident.com' 
where bccrecipients != 'bogus@unumprovident.com' and  bccrecipients is not null

update administration
set email = 'bogus@unumprovident.com'
where email is not null

update employerslocation
set adminemailID = 'bogus@unumprovident.com'
where adminEmailID is not null

update employers
set FromEmailID = 'bogus@unumprovident.com'
where FromEmailID is not null
GO
--select address,* from persons where address!='1 fountain square'
UPDATE 	Persons
SET 	email = 'bogus@unumprovident.com', 
	SSN = left(ssn,4) +
		case (len(cast(substring(ssn,9,2) as int) + EmployersID))
			when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + EmployersID as varchar)
			when 2 then cast(cast(substring(ssn,9,2) as int) + EmployersID as varchar)
			else right(cast(cast(substring(ssn,9,2) as int) + EmployersID as varchar),2)
		end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1),
	Address = '1 Fountain Square',
	Address2 = null,
	Homephone = null
		
UPDATE 	Dependents
SET 	SSN = left(ssn,4) +
		case (len(cast(substring(ssn,9,2) as int) + EmployersID))
			when 1 then cast(0 as varchar) + cast(cast(substring(ssn,9,2) as int) + EmployersID as varchar)
			when 2 then cast(cast(substring(ssn,9,2) as int) + EmployersID as varchar)
			else right(cast(cast(substring(ssn,9,2) as int) + EmployersID as varchar),2)
		end + '-' + substring(ssn,6,1) + right(ssn,1) + substring(ssn,5,1) + substring(ssn,8,1),
	Address = '1 Fountain Square',
	Address2 = null,
	Homephone = null

GO
alter table Persons enable trigger Trg_Persons_Insert
alter table Persons enable trigger Trg_Persons_Update
alter table Persons enable trigger Trg_Persons_History
alter table Dependents enable trigger trg_Dependents_insert
alter table Dependents enable trigger trg_Dependents_update
alter table Dependents enable trigger trg_Dependents_history
GO 

