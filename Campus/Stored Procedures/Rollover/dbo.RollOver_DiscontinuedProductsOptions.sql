SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_DiscontinuedProductsOptions    Script Date: 8/15/2006 9:22:20 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_DiscontinuedProductsOptions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_DiscontinuedProductsOptions]
GO



  /***********************************************************************************  
MODIFICATION HISTORY  
  
    12/2/2002    kbeke    Set discontinued Products and Options termination dates  
    06/11/2002    kbeke    V4.0  
  
    11/11/2002    kbeke    v4.5  
  
    03/17/2003    kbeke    v5.0  
  
***********************************************************************************/  
  
  
  
CREATE procedure RollOver_DiscontinuedProductsOptions (  
    @EmployersID int,   
    @DiscontinuedDate smalldatetime  
)  
  
as   
  
    declare @status int, @OptionsID int, @ProductsID int, @return int  
  
  
  
  
    /*  First Run Discontinued products */  
    declare cProducts cursor for  
        select ProductsID from Products  
        where EmployersID = @EmployersID  
        and ProductPlanEndDate = @DiscontinuedDate  
        and ProductTerminationAppFlag = 0  
        and ProductsID not in (select ProductsID from NextYearProducts)  
         
  
    open cProducts  
    fetch next from cProducts into @ProductsID  
  
    while @@fetch_status = 0  
        begin  
            update Products   
            set ProductTerminationAppFlag = 1,   
                ProductTerminationDate = @DiscontinuedDate  
            where ProductsID = @ProductsID  
  
            select @status = @@error  
            if @status <> 0   
                begin  
                    close cProducts  
                    deallocate cProducts  
                    return (@status)  
                end  
  
            declare cOptions cursor for  
                select OptionsID from Options where ProductsID = @ProductsID  
            open cOptions  
            fetch next from cOptions into @OptionsID  
            while @@fetch_status = 0  
                begin  
  
                    exec @return = Rollover_DiscontinuedOptions @OptionsID, @DiscontinuedDate  
  
                    select @status = @@error  
                      
                    if @status <> 0 or @return <> 0   
                        begin  
                            close cOptions  
                            deallocate cOptions  
  
                            close cproducts  
                            deallocate cProducts  
  
                            if @status = 0   
                                select @status = @return  
  
                            return (@status)  
                        end  
  
                    fetch next from cOptions into @OptionsID  
                end  
            close cOptions  
            deallocate cOptions  
  
            delete AgeEmpProductCarrier where ProductsID = @ProductsID  
            select @status = @@error  
            if @status <> 0  
                begin  
                    close cproducts  
                    deallocate cProducts  
  
                    return (@status)  
                end  
  
            delete EmployersWaitingRule where ProductID = @ProductsID  
            select @status = @@error  
            if @status <> 0  
                begin  
                    close cproducts  
                    deallocate cProducts  
  
                    return (@status)  
                end  
  
            delete EventsProductsConfig where ProductsID = @ProductsID  
            select @status = @@error  
            if @status <> 0  
                begin  
                    close cproducts  
                    deallocate cProducts  
  
                    return (@status)  
                end  
  
            fetch next from cProducts into @ProductsID  
        end  
    close cProducts  
    deallocate cProducts  
  
    /*  next run Discontinued Options */  
  
    declare cOptions cursor for  
        select o.OptionsID   
        from Options o inner join Products p on o.ProductsID = p.ProductsID  
        where o.EmployersID = @EmployersID   
        and o.OptionsID not in (select OptionsID from NextYearOptions)  
        and p.ProductPlanEndDate = @DiscontinuedDate  
        and o.OptionTerminationAppFlag = 0  
  
    open cOptions  
    fetch next from cOptions into @OptionsID  
      while @@fetch_status = 0  
        begin  
  
            exec @return = Rollover_DiscontinuedOptions @OptionsID, @DiscontinuedDate  
            select @status = @@error  
  
            if @status <> 0 or @return <> 0  
                begin  
                    close cOptions  
                    deallocate cOptions  
                    if @status = 0  
                        select @status = @return  
                    return (@status)  
                end  
  
  
            fetch next from cOptions into @OptionsID  
        end  
    close cOptions  
    deallocate cOptions  
  
  
    return (0)  
  
  
  
      
  
  


    



GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

