/****** Object:  Stored Procedure dbo.qry_Dependents_wo_DOBorGender    Script Date: 6/17/2004 10:35:25 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[qry_Dependents_wo_DOBorGender]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[qry_Dependents_wo_DOBorGender]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.qry_Dependents_wo_DOBorGender    Script Date: 6/17/2004 10:35:25 AM ******/
CREATE PROCEDURE [dbo].[qry_Dependents_wo_DOBorGender]
(
     @intPrintSQLOnly int = 0
)

AS

/******************************************************************
Purpose :	run a query weekly to find any people who are flagged as 
			either dependent and beneficiary or dependent but who are missing 
			date of birth or gender or both.

Inputs  :   
		
Authors	:	Karen Beke         	6/27/2003

History:	Thuy Bui			06/17/2004		Modified	Change V50 to V55.

			Richard W Collins	09/14/2004		Modified
												Added additional check for Dependents missing Last Name per TD #1601

			Thuy Bui			01/06/2005		Change V55 to V60.
			
			Richard Collins		04/05/2005		Change stored procedure to use dynamic SQL and pull CampusInc name 
												from eeDatabaseName table.  Also added debugging parameter @intPrintSQLOnly 
												Changes made per TD# 3493
			
			Thuy Bui			06/15/2006		TD #1422			

Notes:		exec qry_Dependents_wo_DOBorGender 
*******************************************************************/

set nocount on

DECLARE @varSQL as varchar(8000)
DECLARE @varCampus as varchar(200)

Select @varCampus = IncCampusDatabaseName from eeDatabaseName 

SET @varSQL = 	
	'
	select	e.Name as ''Employer Name'', 
			p.SSN, 
			p.FirstName,
			p.LastName,
			d.SSN as ''Dependent SSN'',
			d.FirstName as ''Dependent FirstName'',
			d.LastName as ''Dependent LastName'',
			( 
			case d.IsBeneficiary 
				when 1 then ''Beneficiary Only''
				when 2 then ''Dependent Only''
				when 3 then ''Dependent and Beneficiary''
				else ''None''
			end 
			) as ''IsBeneficiary Flag'',
			d.DateOfBirth as ''Dep DateOfBirth'',
			g.GenderName as ''Dep Gender'',
			d.DataChangeDate as ''Dependent DataChangeDate'',
			l.UserName as ''Changed By''
	from 	Dependents d 
			inner join Persons p 						on 	d.PersonsID 	= 	p.PersonsID
			inner join Employers e 						on 	p.EmployersID 	= 	e.EmployersID
			left join ' + @varCampus + '.dbo.Logon l 	on 	d.AuditLogonID 	= 	l.LogonID
			left join eeGender g 						on 	d.eeGenderID 	= 	g.eeGenderID
	where 	(
				(d.DateOfBirth is null or d.DateOfBirth = '''') 	or
				(d.eeGenderID is null or d.eeGenderID = -1)			or
				( LTrim(RTrim(d.LastName)) = '''')
			)
	and 	d.IsBeneficiary in (2, 3)
	and 	d.eeDependentRelationID > 0 
    and 	CHARINDEX(''cancelled'', e.[Name], 1) = 0
	and		DATEDIFF ( m , d.DataChangeDate , getdate() ) < 12
	
	
	select 	e.Name as ''Employer Name'',
			p.SSN,
			p.FirstName,
			p.LastName,
			eps.PersonStatusName,
			d.FirstName as ''Dep FirstName'',
			d.LastName as ''Dep LastName'',
			d.SSN as ''Dependent SSN'',
			edr.RelationshipName,
			(
			case d.IsBeneficiary
				when 1 then ''Ben Only''
				when 2 then ''Dep Only''
				when 3 then ''Both'' 
			end 
			) as ''IsBeneficiary'',
			d.SameAddressAsPerson,
			d.Address,
			d.City,
			d.State,
			d.Zip,
			d.DateOfBirth as ''Dep DateOfBirth'',
			d.DataChangeDate as ''Dependent DataChangeDate'',
			l.UserName as ''Changed By''
	from 	Dependents d
			inner join EmployerDependentRelation edr 	on 	d.EmployersID 			= edr.EmployersID
														and d.eeDependentRelationID = edr.eeDependentRelationID
			inner join Persons p 						on 	d.PersonsID 			= p.PersonsID
			inner join EmployerPersonStatus eps 		on 	p.EmployersID 			= eps.EmployersID
														and p.eePersonStatusID 		= eps.eePersonStatusID
			inner join Employers e 						on 	p.EmployersID 			= e.EmployersID
			left join ' + @varCampus + '.dbo.Logon l 	on 	d.AuditLogonID 			= l.LogonID
	where 	d.SameAddressAsPerson = 0
	and 	(
				(d.Address is null or d.Address = '''')		or
				(d.City is null or d.City = '''')			or
				(d.State is null or d.State = '''')
			)
	-- and 	e.GroupEmployerID <> 5
    and 	CHARINDEX(''cancelled'', e.[Name], 1) = 0
	and		DATEDIFF ( m , d.DataChangeDate , getdate() ) < 12
	order by
			e.EmployersID 
	' 


IF (@intPrintSQLOnly = 1)
	BEGIN
		PRINT (@varSQL)
	END
ELSE
	BEGIN
		EXEC (@varSQL)
	END

GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

