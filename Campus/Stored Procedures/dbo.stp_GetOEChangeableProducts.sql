SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_GetOEChangeableProducts]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_GetOEChangeableProducts]
GO
/******************************************************************************************
PROCEDURE NAME:	stp_GetOEChangeableProducts
AUTHOR:		Pradeep Kumar
DATE CREATED:	01/31/2002
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
06/04/2002	smannam		Added 'Effective Date' as a parameter and included OESchedules 
				and Oe ScheduleProducts tables.
06/18/2002	smannam		Removed 'Effective Date' check
01/09/2002	Pradeep		Change the Logic to Incorporate COB for proper product Order
02/05/2004	yogesh			added flex product to list
********************************************************************************************/

CREATE PROCEDURE [dbo].[stp_GetOEChangeableProducts] (
	@intEventID	INT,
	@intEmployerID	INT,
	@intPersonsID	INT
)

AS
SET NOCOUNT ON

Declare @intClassID int
Declare @intELID int
Declare @dtMaxEndDate smalldatetime
Declare @OESchID int
Declare @intFlag int

Set @intFlag = 0
Select @intClassID = eeClassID, @intELID = employersLocationID from Persons where Personsid = @intPersonsID

if @intEventID = 31 
	Begin
	SELECT DISTINCT P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, 
	P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, p.ProductLongName,	p.TaxSelectionFlag,
	p.ProductCampusTypeFlag, p.BeneficiaryEmployeeFlag, p.ConfirmationPageFlag, p.Prorate
	FROM	NextYearProducts P WHERE P.EmployersID = @intEmployerID  and 
	(P.eeProductTypeID in (8,12,13) or P.ProductsID in 
			( Select Distinct NextYearProducts.ProductsID
			FROM NextYearProducts INNER JOIN NextYearClassesOptions ON  
			NextYearProducts.EmployersID = NextYearClassesOptions.EmployersID
     			AND NextYearProducts.ProductsID = NextYearClassesOptions.ProductsID INNER JOIN OESchedules ON 
    			NextYearClassesOptions.eeClassID = OESchedules.eeClassID AND 
			NextYearClassesOptions.EmployersID = OESchedules.EmployersID
     			INNER JOIN OEScheduleProducts ON OESchedules.OESchedulesID = OEScheduleProducts.OESchedulesID
     			AND NextYearClassesOptions.ProductsID = OEScheduleProducts.ProductsID
			WHERE NextYearClassesOptions.eeClassID = @intClassID 
			AND NextYearClassesOptions.EmployersID = @intEmployerID
			AND DateDiff(day,OESchedules.BeginDate, getdate()) >= 0 
			AND  (NextYearProducts.ProductView in (2,3)  
			OR (NextYearProducts.ProductView  in (1,2) 
			AND NextYearProducts.BeneficiaryFlag = 1))))
	ORDER BY  P.ProductOrder
	End
else
	Begin
	if (Select count(*) from OESchedules where eeClassID = @intClassID and EmployersID = @intEmployerID 
		and EmployersLocationID = @intELID and datediff(day,Begindate,getdate())>= 0 
		and datediff(day,EndDate,getdate()) <= 0)>0
		Begin
		--Select '1'
			SELECT DISTINCT P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, 
			P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, p.ProductLongName,	p.TaxSelectionFlag,
			p.ProductCampusTypeFlag, p.BeneficiaryEmployeeFlag, p.ConfirmationPageFlag , p.Prorate
			FROM	NextYearProducts P WHERE P.EmployersID = @intEmployerID  and 
			(P.eeProductTypeID = 8 or P.ProductsID in 
				( Select Distinct NextYearProducts.ProductsID
 				FROM NextYearProducts 
				INNER JOIN NextYearClassesOptions ON  NextYearProducts.EmployersID = NextYearClassesOptions.EmployersID
		     		AND NextYearProducts.ProductsID = NextYearClassesOptions.ProductsID 
				WHERE NextYearClassesOptions.eeClassID = @intClassID 
				And NextYearProducts.ProductsID  in ( Select ProductsID from 
				OEScheduleProducts where OESchedulesID in ( Select OESchedulesID from OESchedules 
				where  datediff(day,Begindate,getdate())>= 0 
				and datediff(day,EndDate,getdate()) <= 0
				AND eeClassID = @intClassID and Employersid = @intEmployerID and  EmployersLocationID = @intELID))
				AND NextYearClassesOptions.EmployersID = @intEmployerID
				AND  (NextYearProducts.ProductView in (2,3)  
				OR (NextYearProducts.ProductView  in (1,2) 
				AND NextYearProducts.BeneficiaryFlag = 1))))
			UNION
			Select Distinct P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, 
				p.ProductLongName,p.TaxSelectionFlag,p.ProductCampusTypeFlag,p.BeneficiaryEmployeeFlag,p.ConfirmationPageFlag,p.Prorate
			From NextYearProducts P	WHERE P.EmployersID = @intEmployerID and P.ProductView in (2,3) and p.eeProductTypeID in (12,13) and 
			(getdate() <= p.ProductPlanStartDate and getdate() <= p.ProductPlanEndDate)
				
			ORDER BY  P.ProductOrder
		End
	else
		Begin
		--Select '2'
		if (Select count(*) from EventTracker where PersonsID = @intPersonsID and eeEventsID = 2 and StatusFlag <> 0) > 0
			Begin
			Select @dtMaxEndDate = max(Enddate) from OESchedules where eeClassID = @intClassID and EmployersLocationID = @intELID and 
					EmployersID = @intEmployerID and datediff(day,EndDate,getdate())>0
--			Select '@dtMaxEndDate', @dtMaxEndDate
			if @dtMaxEndDate is not null
				Begin
--				Select '@intClassID', @intClassID, '@intEmployerID', @intEmployerID, '@intELID', @intELID
				Select @OESchID = OESchedulesID from OESchedules where eeClassID = @intClassID and EmployersLocationID = @intELID and 
					EmployersID = @intEmployerID and datediff(day,@dtMaxEndDate,enddate)=0
--				Select '@OESchID',@OESchID
				SELECT DISTINCT P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, 
				P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, p.ProductLongName,	p.TaxSelectionFlag,
				p.ProductCampusTypeFlag, p.BeneficiaryEmployeeFlag, p.ConfirmationPageFlag, p.Prorate
				FROM	NextYearProducts P WHERE P.EmployersID = @intEmployerID  and 
				(P.eeProductTypeID = 8 or P.ProductsID in 
					( Select Distinct NextYearProducts.ProductsID
					FROM NextYearClassesOptions 
					INNER JOIN  NextYearProducts ON NextYearClassesOptions.ProductsID = NextYearProducts.ProductsID 
					AND NextYearClassesOptions.EmployersID = NextYearProducts.EmployersID
					INNER JOIN OEScheduleProducts ON OEScheduleProducts.ProductsID = NextYearProducts.ProductsID 
					WHERE NextYearClassesOptions.eeClassID = @intClassID 
					AND NextYearClassesOptions.EmployersID = @intEmployerID
					AND OEScheduleProducts.OESchedulesID = @OESchID
					AND  (NextYearProducts.ProductView in (2,3)  
					OR (NextYearProducts.ProductView  in (1,2) 
					AND NextYearProducts.BeneficiaryFlag = 1))))
				UNION
				Select Distinct P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, 
					p.ProductLongName,p.TaxSelectionFlag,p.ProductCampusTypeFlag,p.BeneficiaryEmployeeFlag,p.ConfirmationPageFlag,p.Prorate
				From NextYearProducts P	WHERE P.EmployersID = @intEmployerID and P.ProductView in (2,3) and p.eeProductTypeID in (12,13) and 
				(getdate() <= p.ProductPlanStartDate and getdate() <= p.ProductPlanEndDate)
					
				ORDER BY  P.ProductOrder
				
				End
			else
				Begin
				--Select '1'
				Set @intFlag = 1
				End
			end
		else
			Begin
			if (Select count(*) from Persons p inner join employersEvents ee on ee.EmployersID = p.employersID 
				where p.personsid = @intPersonsID and ee.eeEventsID = 1 and 
				datediff(day , hiredate, getdate()) < (ee.graceperiod + 1) ) > 0			
				Begin
				Select @dtMaxEndDate = max(Enddate) from OESchedules where eeClassID = @intClassID and EmployersLocationID = @intELID and 
					EmployersID = @intEmployerID and datediff(day,EndDate,getdate())>0
				--Select '@dtMaxEndDate', @dtMaxEndDate
				if @dtMaxEndDate is not null
					Begin
					Select @OESchID = OESchedulesID from OESchedules where eeClassID = @intClassID and 
					EmployersLocationID = @intELID and EmployersID = @intEmployerID and datediff(day,@dtMaxEndDate,enddate)=0
					--Select '@OESchID',@OESchID
					SELECT DISTINCT P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, 
					P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, p.ProductLongName,	p.TaxSelectionFlag,
					p.ProductCampusTypeFlag, p.BeneficiaryEmployeeFlag, p.ConfirmationPageFlag, p.Prorate
					FROM	NextYearProducts P WHERE P.EmployersID = @intEmployerID  and 
					(P.eeProductTypeID = 8 or P.ProductsID in 
						( Select Distinct NextYearProducts.ProductsID
						FROM NextYearClassesOptions 
						INNER JOIN  NextYearProducts ON NextYearClassesOptions.ProductsID = NextYearProducts.ProductsID 
						AND NextYearClassesOptions.EmployersID = NextYearProducts.EmployersID
						INNER JOIN OEScheduleProducts ON OEScheduleProducts.ProductsID = NextYearProducts.ProductsID 
						WHERE NextYearClassesOptions.eeClassID = @intClassID 
						AND NextYearClassesOptions.EmployersID = @intEmployerID
						AND OEScheduleProducts.OESchedulesID = @OESchID
						AND  (NextYearProducts.ProductView in (2,3)  
						OR (NextYearProducts.ProductView  in (1,2) 
						AND NextYearProducts.BeneficiaryFlag = 1))))
					UNION
					Select Distinct P.ProductsID, P.ProductName, P.eeProductTypeID, p.ProductOrder, P.DependentFlag, P.BeneficiaryFlag, P.TaxBasis, P.DependentCheckflag, 
						p.ProductLongName,p.TaxSelectionFlag,p.ProductCampusTypeFlag,p.BeneficiaryEmployeeFlag,p.ConfirmationPageFlag,p.Prorate
					From NextYearProducts P	WHERE P.EmployersID = @intEmployerID and P.ProductView in (2,3) and p.eeProductTypeID in (12,13) and 
					(getdate() between p.ProductPlanStartDate and p.ProductPlanEndDate)
						
					ORDER BY  P.ProductOrder
					End
				else
					Begin
					--Select '1'
					Set @intFlag = 1
					End
				end
			else
				Begin
				--Select '1'
				Set @intFlag = 1
				End
			End
		End
	End
	
If @intFlag = 1
	Begin
	--Select '345'
	SELECT DISTINCT	NextYearProducts.ProductsID, NextYearProducts.ProductName, NextYearProducts.ProductLongName,  
	NextYearProducts.eeProductTypeID, NextYearProducts.ProductOrder,  NextYearProducts.DependentFlag, 
	NextYearProducts.BeneficiaryFlag, NextYearProducts.TaxBasis, NextYearProducts.DependentCheckFlag,   
	NextYearProducts.ProductLongName, NextYearProducts.TaxSelectionFlag, NextYearProducts.ProductCampusTypeFlag,
	NextYearProducts.BeneficiaryEmployeeFlag, NextYearProducts.ConfirmationPageFlag , NextYearProducts.Prorate 
	FROM NextYearClassesOptions 
	INNER JOIN  NextYearProducts ON NextYearClassesOptions.ProductsID = NextYearProducts.ProductsID 
	AND NextYearClassesOptions.EmployersID = NextYearProducts.EmployersID
	INNER JOIN OESchedules ON NextYearClassesOptions.eeClassID = OESchedules.eeClassID
	INNER JOIN OEScheduleProducts ON OESchedules.OESchedulesID = dbo.OEScheduleProducts.OESchedulesID where 0 =1
	End
GO

