SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_report_outbound_validation    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_report_outbound_validation]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_report_outbound_validation]
GO

CREATE PROCEDURE [dbo].[sp_report_outbound_validation]
	@iEmpID	int,
	@iJobID	int

AS

SET NOCOUNT ON

DECLARE @iCount	int

DECLARE @vcSql	varchar(4000)

-- Get Company Name
select	'Company', Name
from	camemployers
where	employerkey = @iEmpID

-- Get Number of Employee Demographic Records loaded into Campus
select	'Employees Records', count(*) AS 'Total'
from	personscampus p
where	p.mapemployersid = @iEmpID
-- and	p.mapjobsid = @iJobID
-- added code to filter out PNM test location 51
and	p.employerslocationid != 51

-- Get Number of Dependent Only Records loaded into Campus
select	'Dependents Records', count(*) AS 'Total'
from	dependentscampus d
where	d.mapemployersid = @iEmpID
-- and	d.mapjobsid = @iJobID

-- Get Number of Employees in each Status Code
select	'Status Code', ps.description AS 'Status Description', count(*) AS 'Total'

from	personscampus AS p 
		INNER JOIN camemployerslocation el ON p.mapemployersid = el.employersid
			AND p.employerslocationid = el.employerslocationid
		INNER JOIN cameepersonstatus ps ON p.eepersonstatusid = ps.eepersonstatusid 

where	p.mapemployersid = @iEmpID
-- and	p.mapjobsid = @iJobID
-- added code to filter out PNM test location 51
-- and	p.employerslocationid != 51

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
		'select	''OrgField'', e.Orgfield' + CONVERT(varchar(10), @iCount) + 'Label,
			''Code'' = case patindex(''%-%'', ofv.orgfieldvalue) 
					when 0 then ''''
					else left(ofv.orgfieldvalue, patindex(''%-%'', ofv.orgfieldvalue) - 2)
				end,
			''Description'' = case patindex(''%-%'', ofv.orgfieldvalue) 
						when 0 then ofv.orgfieldvalue
						else right(ofv.orgfieldvalue, len(ofv.orgfieldvalue) - patindex(''%-%'', ofv.orgfieldvalue) - 1) 
					end,
			count(*) AS ''Total''	

		from	personscampus AS p 
				INNER JOIN camemployerslocation AS el ON p.mapemployersid = el.employersid
					AND p.employerslocationid = el.employerkey
				INNER JOIN camemployers AS e ON el.employersid = e.employersid
				INNER JOIN camorgfieldsvalues AS ofv ON el.employersid = ofv.employersid

		where	p.mapemployersid = ' + CONVERT(varchar(20), @iEmpID) + '
		and	p.mapjobsid = ' + CONVERT(varchar(20), @iJobID) + '
		and 	p.orgfield' + CONVERT(varchar(5), @iCount) + 'id = ofv.orgfieldid 

		group by
			e.Orgfield' + CONVERT(varchar(10), @iCount) + 'Label, ofv.orgfieldvalue

		order by
			ofv.orgfieldvalue'

/*
		'select	e.Orgfield' + CONVERT(varchar(10), @iCount) + 'Label,
			''Code'' = ofv.orgcode,
			''Description'' = ofv.orgfieldvalue,
			count(*) AS ''Total''	
		from	persons p, camemployerslocation el, camemployers e, maporgfieldsvalues ofv
		where	changeflag in (''I'', ''U'')
		and	p.mapemployersid = ' + CONVERT(varchar(20), @iEmpID) + '
		and	p.mapemployersid = el.employersid
		and	el.employersid = e.employersid
		and	el.employersid = ofv.mapemployersid
		and	p.mapjobsid = ' + CONVERT(varchar(20), @iJobID) + '
		and	p.employerslocationid = el.employerslocationid
		and 	p.orgfield' + CONVERT(varchar(5), @iCount) + 'id = ofv.baffrecordid 
		group by
			e.Orgfield' + CONVERT(varchar(10), @iCount) + 'Label, ofv.orgcode, ofv.orgfieldvalue
		order by
			ofv.orgfieldvalue'
*/
	SET @iCount = @iCount + 1

	-- PRINT @vcSql
	EXEC(@vcSql)
END

-- Count of Employees by ClassID by Product ID by Option ID
select	'ClassID', c.classname AS 'Class Description', prd.productname AS 'Product Description', o.optionname AS 'Option Description', count(*) AS 'Total'

from	PersonsCampus AS p
		INNER JOIN PersonCoverageCampus AS pc ON p.mapemployersid = pc.mapemployersid	
			AND p.personsid = pc.personsid
		INNER JOIN camClasses AS c ON p.mapemployersid = c.employersid	
			AND p.eeclassid = c.eeclassid
		INNER JOIN camProducts AS prd ON p.mapemployersid = prd.employersid	
			AND pc.productsid = cast(prd.employerkey as int)
		INNER JOIN camOptions AS o ON p.mapemployersid = o.employersid	
			AND pc.optionsid = cast(o.employerkey as int)
			AND prd.productsid = o.productsid

where	p.mapemployersid = @iEmpID

group by
	c.classname, prd.productname, o.optionname

order by
	c.classname, prd.productname, o.optionname

RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

