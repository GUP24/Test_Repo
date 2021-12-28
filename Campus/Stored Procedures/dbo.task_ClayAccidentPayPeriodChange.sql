
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

create procedure stage.task_ClayAccidentPayPeriodChange
as
/*
Procedure: To Update the Pay Period cost amount for the Unadministred Accident Product for Clay 
			(Plane.biz can't do a rounding adjustment for this client)
Created By:	Subhash Darisipudi
Date:		8/6/2008

Modification:	Couple more costs need to be adjusted QC # 9128
Modified By:	Subhash
Date:			9/12/2008

Modification:	Future Effective coverages (AppPC) included QC# 6450
Modified By:	Subhash
Date:			12/8/2008

Modification:	New roundings added QC# 9128
Modified By:	Subhash
Date:			09/16/2009

*/

Declare @ProductsID int

Select @ProductsID = isnull(IDValue,0)
From CampusTaskIDValue
Where TaskID = 42
	and IDFieldName like 'ProductsID'

--NY
update nextyearpersoncoverage
set PayPeriodCostPost = CASE PayPeriodCostPost	When 8.90 Then 8.89
												When 23.10 Then 23.09
												When 13.98 Then 13.97
												When 18.03 Then 18.02
												When 13.96 Then 13.97
												When 18.01 Then 18.02
												Else PayPeriodCostPost
						End
where productsid = @ProductsID 
	and payperiodcostpost in (8.90, 23.10, 13.98, 18.03, 13.96, 18.01)


-- CY: Change only applicable after rollover as of 8/6/08
update personcoverage
set PayPeriodCostPost = CASE PayPeriodCostPost When 8.90 Then 8.89
												When 23.10 Then 23.09
												When 13.98 Then 13.97
												When 18.03 Then 18.02
												When 13.96 Then 13.97
												When 18.01 Then 18.02
												Else PayPeriodCostPost
						End
where productsid = @ProductsID 
	and payperiodcostpost in (8.90, 23.10, 13.98, 18.03, 13.96, 18.01)
	--and getdate() > '10/1/2008' -- don't need that any more as the date passed 12/8/08

update apppersoncoverage
set PayPeriodCostPost = CASE PayPeriodCostPost When 8.90 Then 8.89
												When 23.10 Then 23.09
												When 13.98 Then 13.97
												When 18.03 Then 18.02
												When 13.96 Then 13.97
												When 18.01 Then 18.02
												Else PayPeriodCostPost
						End
where productsid = @ProductsID 
	and payperiodcostpost in (8.90, 23.10, 13.98, 18.03, 13.96, 18.01)


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO