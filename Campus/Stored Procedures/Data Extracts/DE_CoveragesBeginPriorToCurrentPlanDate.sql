SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		DE_CoveragesBeginPriorToCurrentPlanDate
CAMPUS VERSION:	9.12 
DATE CREATED:	[11/16/2009] 
AUTHOR: 	[Subhash Darisipudi]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
***************************************************************************************************/

CREATE PROCEDURE stage.DE_CoveragesBeginPriorToCurrentPlanDate 
(@AdminID int , @EmployersID int)

AS

SET NOCOUNT ON

select p.firstname as [FName],
p.lastname as [LName],
p.middlename as [MName],
p.SSN,
p.hiredate as [Hire Date],
cls.ClassName as [Class],
eps.PersonStatusName as [Person Status],
pr.ProductName as [ProductName],
o.OptionName as [OptionName],
pc.CoverageBeginDate as [Coverage Start Date],
pr.productplanstartdate
from personcoverage pc
	inner join persons p on pc.personsid = p.personsid and p.employersid = @EmployersID
	inner join classes cls on p.eeClassID = cls.eeClassID and cls.employersid = @EmployersID
	inner join employerpersonstatus eps on p.eePersonStatusID = eps.eePersonStatusID and eps.employersid = @EmployersID
	inner join products pr on pc.productsid = pr.productsID and pr.employersid = @EmployersID
	inner join options o on pc.optionsid = o.optionsid and o.employersid = @EmployersID
	inner join EmpLocationAdmin ela ON ela.EmployersLocationID = p.EmployersLocationID and ela.EmployersID = p.EmployersID
	inner join EmployersLocation el ON el.EmployersID = p.EmployersID and el.EmployersLocationID = p.EmployersLocationID
where pc.employersid = @EmployersID
	and ela.AdministrationID = @AdminID
	and pc.coveragebegindate < pr.productplanstartdate
	and pc.coverageenddate is null
order by p.SSN, pr.ProductsID

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO