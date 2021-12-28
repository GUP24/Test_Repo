
if exists (select * from sysobjects where id = object_id(N'[dbo].[DE_PremiumProcessingAllocationsAndRates]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[DE_PremiumProcessingAllocationsAndRates]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.DE_PremiumProcessingAllocationsAndRates

AS

/********************************************************************************
FOR:		The purpose would be to identify those members that have not been changed to the new rate structure. 
			DE12 ISD Specification.
CAMPUS VERSION: [6.6]
DATE CREATED:	[3/7/2013]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

Select 
	p.LastName [Last Name],
	p.FirstName [First Name],
	p.SSN [SSN],
	el.EmployerKey [Location Number],
	el.Name [Location Name],
	o.OptionName [Option],
	pc.MonthlyCostPost [Monthly Amount Due],
	isnull(pppb.Balance, 0) [Premium Balance],
	o.OptionTerminationDate [Option Term Date], 
	pc.PaidThroughDate [Paid Thru Date],
	ofv.OrgFieldValue [Premium Payment Type],
	ppEL.Name [Premium Payment Location], 
	pp.PaymentAmount [Premium Payment Amount], 
	pp.PaymentDate [Pay Date],
	pp.DataChangeDate [Date UP Received Paycheck]

From Persons p
	inner join employerslocation el on p.employerslocationid = el.employerslocationid
	inner join personcoverage pc on p.personsid = pc.personsid
	inner join options o on pc.optionsid = o.optionsid
	left join PremiumPersonProductBalance pppb on p.personsid = pppb.personsid
	inner join (PremiumPayment pp 
				inner join eePaymentType eePT on pp.eePaymentTypeID = eePT.eePaymentTypeID and eePT.eePaymentTypeID not in (4,5)
				inner join EmployersLocation ppEL  on pp.EmployersLocationID = ppEL.EmployersLocationID)on p.personsid = pp.personsid
	inner join PersonOrgValue pov on p.personsid = pov.personsid
	inner join OrgFieldsValues ofv on pov.OrgField1ID = ofv.OrgFieldID and pov.EmployersID = ofv.EmployersID
	
Where pc.employersid = 68
	and pc.productsid = 1245
	and o.optionsid in (5058, 5059, 5060, 5061)
	and pc.CoverageEndDate is Null
	and pc.MonthlyCostPost != isnull(pp.PaymentAmount,0)
	and pp.PaymentDate >= '3/1/2013'

order by p.LastName	, p.FirstName, p.SSN	
	


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

