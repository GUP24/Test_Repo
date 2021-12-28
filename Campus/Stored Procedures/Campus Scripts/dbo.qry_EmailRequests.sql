/****** Object:  Stored Procedure dbo.qry_EmailRequests    Script Date: 1/25/2006 8:55:30 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[qry_EmailRequests]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[qry_EmailRequests]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.qry_EmailRequests    Script Date: 1/25/2006 8:55:31 AM ******/



CREATE PROCEDURE [dbo].[qry_EmailRequests]
	(
		@EndDateRange smalldatetime = null, 
		@NumberOfDays int = 7
	)

AS


/******************************************************************
Purpose :	This query will return the emails that have been requested during 
    the specified date range, along with basic info & send status 

Inputs  :   @EndDateRange - defaults to getdate()
            @NumberOfDates - num of days counting backwards from @EndDateRange
		
Authors	:	Karen Beke         6/10/2003

History:	

Notes:		



exec 	qry_EmailRequests

exec qry_EmailRequests '6/10/2003', 20

*******************************************************************/

if @EndDateRange is null
	set @EndDateRange = GetDate()


select 	e.Name as 'Employer', 
		el.Name as 'Location', 
		p.PersonsID,
		p.FirstName, 
		p.LastName, 
		t.EmailTypeDescription, 
		r.EnteredTime, 
		(case r.SentFlag when 0 then 'Not Sent'
						 when 1 then 'Send Successful'
						 when 2 then 'Error Sending'
						 when 3 then 'Not Configured to Send'
						 when 5 then 'Not Sent - Config Issue'
						 else 'Send Fail'
		end ) as 'Send Status', 
		r.SentTime, 
		r.ToRecipient, 
		r.ccRecipient, 
		r.bccRecipient, 
		cl.ClassName, 
		eps.PersonStatusName
from 	EmailRequests r 
		inner join eeEmailTypes t 			on 	r.eeEmailTypeID = t.eeEMailTypesID
		inner join Persons p 				on 	r.PersonsID = p.PersonsID 
		inner join Employers e 				on 	p.EmployersID = e.EmployersID
		inner join EmployersLocation el 	on 	p.EmployersLocationID = el.EMployersLocationID
		inner join Classes cl 				on 	p.EmployersID = cl.EMployersID 
											and p.eeClassID = cl.eeClassID
		left join EmployerPersonStatus eps 	on 	p.EmployersID = eps.EmployersID 
											and p.eePersonStatusID = eps.eePersonStatusID
where 	datediff(day, EnteredTime, @EndDateRange) <= @NumberOfDays
order by 
		e.EmployersID, 
		el.EMployersLocationID, 
		p.LastName, 
		p.FirstName, 
		r.EnteredTime


GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

