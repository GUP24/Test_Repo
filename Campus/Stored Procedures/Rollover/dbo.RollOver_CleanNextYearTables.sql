SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_CleanNextYearTables    Script Date: 8/15/2006 9:22:20 AM ******/
--if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_CleanNextYearTables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
--drop procedure [dbo].[RollOver_CleanNextYearTables]
--GO

-- EXEC dba.StageToDBO

  
CREATE procedure STAGE.RollOver_CleanNextYearTables (  
    @EmployersID int,   
    @PlanStartDate smalldatetime  
)  
  
AS

/***********************************************************************************  
MODIFICATION HISTORY  
  
    12/3/2001       kbeke    	Cleans out the OE and Next year tables AFTER a successful rollover has been completed
    07/31/2002    	kbeke    	V4.0  
    12/02/2002    	kbeke    	v4.5  
    03/24/2003   	kbeke    	v5.0  
    05/10/2004		kbeke    	added NYPendingPersLevelCoverage table
	03/13/2007	 	rcollins	Removed Transaction
	03/13/2007		subhash		Added Exchange tables in the clean up process
	11/01/2007		Carlis		Added NextYearDefaultAllocationProcessed table
	01/05/2009		BViall		Fixed NextYearSalaries query
	01/05/2009		BViall		TD9478 - Added AE Features
	03/31/2009		BViall		TD8980 - Added NextYearEmployersQuestion table
***********************************************************************************/
  
   /*   
	DECLARE	@EmployersID int, 
           	@PlanStartDate smalldatetime
       
	SET		@EmployersID	= 53
	SET		@PlanStartDate	= '2007-02-01 00:00:00'
   
	select	*
	from	employers
	where	employersid = 53
   
   select distinct ProductPlanStartDate from nextyearproducts where employersid = 53
   select count(*) from nextyearpersoncoverage where employersid = 53 
 
	select ProductPlanStartDate, * from NextYearProducts where EmployersID = 19  
	exec Rollover_CleanNextYearTables 19, '7/1/2002'
   */
 
    declare @status int, @FVID int  
  
--BEGIN TRANSACTION
  
/** NextYearDependentCoverage **/   
    delete	dc  
    from	NextYearDependentCoverage dc 
	inner join NextYearPersonCoverage pc 
		on	dc.PersonsCoverageID	= pc.PersonsCoverageID  
    inner join NextYearProducts p 
		on	pc.ProductsID			= p.ProductsID  
    where	pc.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
				--ROLLBACK TRANSACTION  
				return @status  
			end  

  
/** NextYEarPendingPersLevelCoverage **/  
    delete	pplc  
    from	NextYearPendingPersLevelCoverage pplc 
	inner join NextYearOptionsLevels ol 
		on	pplc.OptionsLevelsID	= ol.OptionsLevelsID  
	inner join NextYearProducts p 
		on	ol.ProductsID			= p.ProductsID  
    where	pplc.EmployersID		= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
				--ROLLBACK TRANSACTION  
				return @status  
			end  

  
/** NextYear PendingPersCoverage **/  
    delete	ppc  
    from	NextYearPendingPersCoverage ppc 
	inner join NextYearProducts p 
		on	ppc.ProductsID			= p.ProductsID  
    where	ppc.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
				--ROLLBACK TRANSACTION  
				return @status  
			end  

  
/** RejectedNYPendingPersCoverage **/  
    delete	rppc  
    from	RejectedNYPendingPersCoverage rppc 
	inner join NextYearProducts p 
		on	rppc.ProductsID			= p.ProductsID  
    where	rppc.EmployersID		= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate   
  
		select @status = @@error  
		if @status <> 0  
			begin  
				--ROLLBACK TRANSACTION  
				return @status  
			end    
  
  
/** NextYearBenCvgPer **/    
    delete	bc   
    from	NextYearBenCvgPer bc 
	inner join NextYearProducts p 
		on	bc.ProductsID			= p.ProductsID  
    where	p.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
				--ROLLBACK TRANSACTION  
				return @status  
			end  

  
/** NextYearPersonsLevelCoverage **/  
    delete	plc  
    from	NextYearPersonsLevelCoverage plc 
	inner join NextYearOptionsLevels ol 
		on	plc.OptionsLevelsID		= ol.OptionsLevelsID  
	inner join NextYearProducts p 
		on	ol.ProductsID			= p.ProductsID  
    where	plc.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			   -- ROLLBACK TRANSACTION  
				return @status  
			end  
  
  
/** NextYearPersonCoverage **/  
    delete	pc  
    from	NextYearPersonCoverage pc 
	inner join NextYearProducts p 
		on	pc.ProductsID			= p.ProductsID  
    where	pc.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			   -- ROLLBACK TRANSACTION  
				return @status  
			end  
  
  
/** NextYearEmpLocationOptions **/  
    delete	lo   
    from	NextYearEmpLocationOptions lo 
	inner join NextYearOptions o 
		on	lo.OptionsID			= o.OptionsID  
	inner join NextYearProducts p 
		on	o.ProductsID			= p.ProductsID  
    where	p.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			   -- ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearEmpStateOpts **/  
    delete	so  
    from	NextYEarEmpStateOpts so 
	inner join NextYearOptions o 
		on	so.OptionsID			= o.OptionsID   
	inner join NextYearProducts p 
		on	o.ProductsID			= p.ProductsID  
    where	p.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			  --  ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearEmpZipCodesOpts **/  
    delete	zo  
    from	NextYearEmpZipCodesOpts zo 
	inner join NextYearOptions o 
		on	zo.OptionsID			= o.OptionsID  
	inner join NextYearProducts p 
		on	o.ProductsID			= p.ProductsID  
    where	zo.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			  --  ROLLBACK TRANSACTION  
				return @status  
			end  
  
  
/** NextYearEmployersZipCodes **/    
    if ( (select count(*) from NextYearEmpZipCodesOpts zo where zo.EmployersID = @EmployersID ) = 0 )  
        begin   
            delete	NextYEarEmployersZipCodes 
			where	EmployersID = @EmployersID  
				select @status = @@error  
				if @status <> 0  
					begin  
				   --     ROLLBACK TRANSACTION  
						return @status  
					end  
        end   
  
  
/** NextYearFormulaValues & NextYearFormulaValCosts **/  
    declare f cursor for   
        select	FormulaValuesID   
        from	NextYearFormulaValues f 
		inner join NextYearProducts p 
			on	f.ProductsID			= p.ProductsID  
        where	f.EmployersID			= @EMployersID 
			and p.ProductPlanStartDate	= @PlanStartDate  
  
    open f  
    fetch next from f into @FVID  
    while @@fetch_status = 0  
        begin  
            delete	NextYearFormulaValues 
			where	FormulaValuesID = @FVID  
  
				select @status = @@error  
				if @status <> 0  
					begin  
					 --   ROLLBACK TRANSACTION  
						return @status  
					end  
  
            delete	NextYearFormulaValCosts 
			where	FormulaValuesID = @FVID  
  
				select @status = @@error  
				if @status <> 0  
					begin  
				   --     ROLLBACK TRANSACTION  
						return @status  
					end
  
            fetch next from f into @FVID  
        end  
    close f  
    deallocate f  
  
  
/** NextYearFormula **/  
    delete	f  
    from	NextYearFormula f 
	inner join NextYearProducts p 
		on	f.ProductsID			= p.ProductsID  
    where	f.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end  
  
  
/** NextYearOptionsCvgLevles **/  
    delete	co   
    from	NextYearOptionsCvgLevels co 
	inner join NextYearOptions o 
		on	co.OptionsID			= o.OptionsID  
	inner join NextYearProducts p 
		on	o.ProductsID			= p.ProductsID  
    where	co.EmployersID			= @EmployersID  
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			 --   ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearEmpNegOptions **/
    delete	en   
    from	NextYearEmpNegOptions en 
	inner join NextYearProducts p 
		on	en.ProductsID			= p.ProductsID  
    where	en.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			--    ROLLBACK TRANSACTION  
				return @status  
			end 
 
  
/** NextYearClassesOptions **/
    delete	co   
    from	NextYearClassesOptions co 
	inner join NextYearProducts p 
		on	co.ProductsID			= p.productsID  
	where	co.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYEarDefaultProductCoverage **/  
    delete	nd  
    from	NextYearDefaultProductCoverage nd 
	inner join NextYearProducts p 
		on	nd.ProductsID			= p.ProductsID  
    where	nd.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
			--    ROLLBACK TRANSACTION  
				return @status  
			end


/** Exchange Table for NextYear Options**/
	delete 
	from	Exg_Column_Map
	where	PI_Campus_Employers_ID = @EmployersID
		and	EE_Column_ID= 6 
		and	PI_Campus_Value in (Select	nyo.OptionsID 
								from	NextYearOptions nyo 
								inner Join NextYearProducts nyp 
									on	nyp.ProductsID				= nyo.ProductsID
								where	nyo.EmployersID				= @EmployersID 
									and nyp.ProductPlanStartDate	= @PlanStartDate)
	
		select @status = @@error
		if @status <> 0
		begin
			--ROLLBACK TRANSACTION
			return (@status)
		end

  
/** NextYearOptionsLevelsText **/  
    delete	lt  
    from	NextYearOptionsLevelsText lt 
	inner join NextYearProducts p 
		on	lt.ProductsID			= p.ProductsID  
    where	lt.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		 --       ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearOptionsLevels **/  
    delete	lt  
    from	NextYearOptionsLevels lt 
	inner join NextYearProducts p 
		on	lt.ProductsID			= p.ProductsID  
    where	lt.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end
  
  
/** NextYearOptions **/  
    delete	o  
    from	NextYearOptions o 
	inner join NextYearProducts p 
		on	o.ProductsID			= p.ProductsID  
    where	o.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearAgeEmpProductCarrier **/  
    delete	a  
    from	NextYearAgeEmpProductCarrier a 
	inner join NextYearProducts p 
		on	a.ProductsID			= p.ProductsID  
    where	a.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end  
  
/** NextYearDependencyProducts **/  
    delete	d  
    from	NextYearDependencyProducts d 
	inner join NextYearProducts p 
		on	d.PrimaryProductID		= p.ProductsID  
    where	d.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @planStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end    
  
  
/** NextYearEmployersOptionWaitingRule **/  
    delete	o  
    from	NextYearEmployersOptionWaitingRule o 
	inner join NextYearEmployersWaitingRule w 
		on	o.EmployerWaitingRuleID	= w.EmployerWaitingRuleID 
	inner join NextYearProducts p 
		on	w.ProductID				= p.productsID  
    where	w.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end
			
  
/** NextYearEmployersWaitingRule **/  
    delete	w  
    from	NextYearEmployersWaitingRule w 
	inner join NextYearProducts p 
		on	w.ProductID				= p.productsID  
    where	w.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearEventsProductsConfig **/  
    delete	v  
    from	NextYearEventsProductsConfig v 
	inner join NextYearProducts p 
		on	v.ProductsID			= p.productsID  
    where	v.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartdate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		 --       ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearSegmentedCoverageAmounts **/  
    delete	s  
    from	NextYearSegmentedCoverageAmount s 
	inner join NextYearProducts p 
		on	s.ProductsID			= p.ProductsID  
    where	s.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end  
  
  
/** EmployersCustomizeMessage **/  
    delete	c   
    from	EmployersCustomizeMessage c 
	inner join NextYearProducts p 
		on	c.ProductsID			= p.ProductsID  
    where	c.CurrentAEFlag			= 1 
		and c.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate 
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end    
  

/** OEDefaults **/
    delete	o
    from	OEDefaults o 
	inner join NextYearProducts p 
		on	o.productsID			= p.ProductsID  
    where	o.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		   --     ROLLBACK TRANSACTION  
				return @status  
			end 
 
  
/** OEDefaultReplaceOptions **/  
    delete	o  
    from	OEDefaultReplaceOptions o 
	inner join NextYearProducts p 
		on	o.productsID			= p.ProductsID  
    where	o.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end

  
/** OEScheduleProducts **/  
    delete	o  
    from	OEScheduleProducts o 
	inner join nextYearProducts p 
		on	o.productsID			= p.ProductsID  
    where	p.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end

  
/** OESchedules **/
    delete	OESchedules   
    where	EmployersID		= @EmployersID   
		and OESchedulesID	not in (select	OESchedulesID 
									from	OEScheduleProducts 
									where	EmployersID = @EmployersID)  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end

  
/** OEEmployerPlanInfo **/  
    delete	OEEmployerPlanInfo  
    where	EmployersID = @EmployersID  
		and OEEmployerPlanInfoID	not in (select	OEEmployerPlanInfoID 
											from	OESchedules 
											where	EmployersID = @EmployersID)  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end

  
/** Exchange Table for NextYear Products**/
	delete 
	from	Exg_Column_Map
	where	PI_Campus_Employers_ID	= @EmployersID	
		and	EE_Column_ID			= 7 
		and	PI_Campus_Value			in (select	nyp.ProductsID 
										from	NextYearProducts nyp
										where	nyp.EmployersID				= @EmployersID 
											and nyp.ProductPlanStartDate	= @PlanStartDate)
	
		select @status = @@error
		if @status <> 0
		begin
			--ROLLBACK TRANSACTION
			return (@status)
		end


/** NextYearEmployersQuestion **/ 
    delete	nyeq  
    from	NextYearEmployersQuestion nyeq 
	inner join NextYearProducts p 
		on	p.ProductsID			= nyeq.ProductsID  
    where	p.EmployersID			= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate 

		select @status = @@error  
			if @status <> 0  
				begin  
			   --     ROLLBACK TRANSACTION  
					return @status  
				end

  
/** NextYearProducts **/  
    delete	NextYearProducts 
	where	EmployersID				= @EmployersID 
		and ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end   
  
  
/** NextYearSalaries **/    
    delete	s  
    from	NextYearSalaries s 
	inner join	Persons p 
		on	s.PersonsID				= p.PersonsID  
    left join	OESchedules o 
		on	p.EmployersLocationID	= o.EmployersLocationID 
		and p.eeClassID				= o.eeClassID  
    where	s.EmployersID		= @EmployersID 
		and o.OESchedulesID		is null  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		  --      ROLLBACK TRANSACTION  
				return @status  
			end  
  
  
/** PersonForcedStep **/
    delete	s  
    from	PersonForcedStep s 
	inner join Persons p 
		on	s.PersonsID = p.PersonsID  
	left join OESchedules o 
		on	p.EmployersLocationID	= o.EmployersLocationID
		and p.eeClassID				= o.eeClassID  
    where	p.EmployersID			= @EmployersID 
		and s.eeEventsID			in (2,31)   
		and o.EmployersID			= @EmployersID 
		and o.OESchedulesID			is null  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		 --       ROLLBACK TRANSACTION  
				return @status  
			end

  
/** NextYearDefaultAllocationProcessed **/  
	delete	nydap
	from	NextYearDefaultAllocationProcessed nydap 
	inner join NextYearProducts p 
		on	nydap.ProductsID		= p.ProductsID  
    where	nydap.EmployersID		= @EmployersID 
		and p.ProductPlanStartDate	= @PlanStartDate  
  
		select @status = @@error  
		if @status <> 0  
			begin  
		 --       ROLLBACK TRANSACTION  
				return @status  
			end 
 

/** NextYearPayCalendar & NextYearPayCycle & NextYearSalLabels **/
    if ( ( (select	count(*) 
			from	NextYearProducts 
			where	EmployersID				= @EmployersID 
				and	ProductPlanStartDate	> @PlanStartDate) = 0)   
	and   
         ( (select	count(*) 
			from	NextYearSalaries s 
			inner join Persons p 
				on	s.PersonsID		= p.PersonsID 
			where	p.EmployersID	= @EmployersID) = 0)  
        )   
        begin
          
			delete	NextYearPayCalendar 
			where	PayCycleID	in (select	PayCycleID 
									from	NextYearPayCycle 
									where	EmployersID	= @EmployersID)
  
				select @status = @@error  
				if @status <> 0  
					begin  
				   --     ROLLBACK TRANSACTION  
						return @status  
					end

          
            delete	NextYearPayCycle 
			where	EmployersID = @EmployersID
  
				select @status = @@error  
				if @status <> 0  
					begin  
				   --     ROLLBACK TRANSACTION  
						return @status  
					end


            delete	NextYearSalLabels 
			where	EmployersID = @EmployersID 
 
				select @status = @@error  
				if @status <> 0  
					begin  
				   --     ROLLBACK TRANSACTION  
						return @status  
					end  
        end

  
/** EmployersFeatures **/  
	delete	EmployersFeatures
	where	eeFeaturesID	in (22,48)
		and	EmployersID		= @EmployersID  

		select @status = @@error  
			if @status <> 0  
				begin  
			   --     ROLLBACK TRANSACTION  
					return @status  
				end


/** EmployersCustomizeMessage **/
	delete	EmployersCustomizeMessage
	where	eeFeaturesID	in (22,48)
		and	EmployersID		= @EmployersID  

		select @status = @@error  
			if @status <> 0  
				begin  
			   --     ROLLBACK TRANSACTION  
					return @status  
				end
  
  
  
--  COMMIT TRANSACTION  
return (0)

GO

SET QUOTED_IDENTIFIER OFF 
GO

SET ANSI_NULLS ON 
GO


EXEC dba.StageToDBO
GO