SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_report_initial_load_validation_Bulk_Load    Script Date: 4/5/2002 10:25:50 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_report_initial_load_validation_Bulk_Load]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_report_initial_load_validation_Bulk_Load]
GO

CREATE PROCEDURE [dbo].[sp_report_initial_load_validation_Bulk_Load]
	@iEmpID	int,
	@iJobID	int

AS

/*
DECLARE		@iEmpID	int,
			@iJobID	int

SELECT		@iEmpID	=	xxx,
			@iJobID	=	xxx
*/

SET NOCOUNT ON

DECLARE @iCount	int

DECLARE @vcSql	varchar(4500)

-- Get Company Name
select	'Company Name' = Name
from	Employers
where	EmployerKey = CAST(@iEmpID AS VARCHAR)


-- Get Number of Employee Demographic Records loaded into pus
select	'Record Type' = 'Employees Records', 
		count(*) AS 'Total'
from	Persons50 AS p
where	changeflag in ('I', 'U', 'P', 'S')
and		p.mapjobsid = @iJobID


-- Get Number of Dependent Only Records loaded into pus
select	'Record Type' = 'Dependents Records', 
		count(*) AS 'Total'
from	dependents50 d
where	changeflag in ('I', 'U', 'P', 'S')
and		d.mapjobsid = @iJobID


-- Get Number of Employees in each Status Code
select	ps.description AS 'Status Description', 
		count(*) AS 'Total'
from	Persons50 AS p
		INNER JOIN Employers 			AS CE 	ON 	CE.[EmployersID]		=	p.[EmployersID]
												AND	CE.EmployerKey 			= 	CAST(p.mapemployersid AS VARCHAR)
		INNER JOIN employerslocation 	AS el 	ON 	el.EmployersID 			= 	CE.EmployersID
												AND el.employerslocationid 	= 	p.employerslocationid
		INNER JOIN eepersonstatus 		AS ps 	ON 	ps.eepersonstatusid 	= 	p.eepersonstatusid 
where	p.changeflag in ('I', 'U', 'P', 'S')
and		p.mapjobsid = @iJobID
group by
		ps.description
order by
		ps.description
		

-- Get Number of Employees in each Company Defined OrgField
-- Need to do this for Orgfield1 to Orgfield9

SET @iCount = 1

-- Test
-- WHILE @iCount < 2
WHILE @iCount < 10
BEGIN
	SET @vcSql = 
		'
		select	EOL.Orgfield' + CAST(@iCount AS varchar) + 'Label,
				''Code'' = 
					case patindex(''%-%'', ofv.orgfieldvalue) 
						when 0 then ''''
						else left(ofv.orgfieldvalue, patindex(''%-%'', ofv.orgfieldvalue) - 1)
					end,
				''Description'' = 
					case patindex(''%-%'', ofv.orgfieldvalue) 
						when 0 then ofv.orgfieldvalue
						else right(ofv.orgfieldvalue, len(ofv.orgfieldvalue) - patindex(''%-%'', ofv.orgfieldvalue) - 0) 
					end,
				count(*) AS ''Total''	
		from	Persons50 AS p 
				INNER JOIN employers 			AS e	ON 	e.employerkey 			= 	CAST(p.mapEmployersID AS VARCHAR)
				INNER JOIN employerslocation 	AS el 	ON 	e.employersid 			= 	el.employersid
														AND p.employerslocationid 	= 	el.employerslocationid
				INNER JOIN orgfieldsvalues 	AS ofv 		ON 	el.employersid 			= 	ofv.employersid
				INNER JOIN EmployerOrgLabel AS EOL 		ON 	EOL.EmployersID 		= 	e.EmployersID
				INNER JOIN PersonOrgValue50 AS OrgVal	ON 	OrgVal.EmployersID 		= 	p.EmployersID
														AND OrgVal.PersonsID 		= 	p.PersonsID
		where	p.changeflag IS NOT NULL
		and		p.mapjobsid = ' + CONVERT(varchar(20), @iJobID) + '
		and 	OrgVal.orgfield' + CONVERT(varchar(5), @iCount) + 'ID = ofv.OrgFieldID
		group by
				EOL.Orgfield' + CONVERT(varchar(10), @iCount) + 'Label, 
				ofv.orgfieldvalue
		order by
				ofv.orgfieldvalue
		'

	SET @iCount = @iCount + 1

	-- PRINT @vcSql
	EXEC(@vcSql)
END

-- Count of Employees by ClassID by Product ID by Option ID
select	c.classname AS 'Class Description', 
		prd.productname AS 'Product Description', 
		o.optionname AS 'Option Description', 
		count(*) AS 'Total'
from	Persons50 AS p
		INNER JOIN Employers 			AS CE 	ON 	CE.EmployerKey 		= 	CAST(p.mapemployersid AS VARCHAR)
		INNER JOIN AppPersonCoverage50 	AS pc 	ON 	p.mapemployersid 	= 	pc.mapemployersid	
												AND p.personsid 		= 	pc.personsid
		INNER JOIN Classes 				AS c 	ON 	CE.employersid 		= 	c.employersid	
												AND p.eeclassid 		= 	c.eeclassid
		INNER JOIN Products 			AS prd 	ON 	CE.employersid 		= 	prd.employersid	
												AND pc.productsid 		= 	prd.productsid
		INNER JOIN Options 				AS o 	ON 	CE.employersid 		= 	o.employersid	
												AND pc.productsid 		= 	o.productsid
												AND pc.optionsid 		= 	o.optionsid
where	p.mapemployersid = @iEmpID
and		p.changeflag in ('I', 'U', 'P', 'S')
group by
		c.classname, 
		prd.productname, 
		o.optionname
order by
		c.classname, 
		prd.productname, 
		o.optionname

RETURN



GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

