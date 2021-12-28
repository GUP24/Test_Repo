declare @EmployersID as int
declare @ProductsID as int
declare @eeAspPageID as int
declare @cy_eeAspPageID as int
declare @PersonsAdminFlag as int
declare @PlanStartDate as datetime

set @EmployersID = 83
set @PlanStartDate = '1/1/2007'

    declare cMess cursor for       
        select m.ProductsID, m.eeAspPageID, m.PersonsAdminFlag  
        from EmployersCustomizeMessage m inner join NextYearProducts p on m.ProductsID = p.ProductsID  
        where m.EmployersID = @EmployersID   
        and m.CurrentAEFlag = 1  
        and p.ProductPlanStartDate = @PlanStartDate  
  
    open cMess  
    fetch next from cMess into @ProductsID, @eeAspPageID, @PersonsAdminFlag  
    while @@fetch_status = 0  
        begin  
  
            select @cy_eeAspPageID = (case @eeAspPageID when 34 then 5  
                                                        when 35 then 33  
                                                        when 37 then 6  
                                                        when 38 then 36  
                                                        when 43 then 12  
                                                        when 44 then 42  
                                                        when 46 then 13  
                                                        when 47 then 45  
                                                        when 53 then 23  
                                                        when 54 then 52  
                                                        when 56 then 22  
                                                        when 57 then 55  
                                                        when 59 then 24  
                                                        when 60 then 58  
                                                        when 62 then 25  
                                                        when 63 then 61  
                                                        when 65 then 26  
                                                        when 66 then 64  
                                                        when 71 then 41  
                                                        when 72 then 70  
                                                        when 75 then 73  
                        when 76 then 74  
                                                        when 82 then 81  
                                                        when 84 then 83  
                                                        when 92 then 89  
                                                        when 93 then 91  
                                                        when 95 then 90  
                                                        when 96 then 94  
                                      end)  
  

                    select 'Gonna do ProductsID ' , @ProductsID, @eeAspPageID, @cy_eeAspPageID  
  
                    if (exists (select * from EmployersCustomizeMessage where ProductsID = @ProductsID and eeAspPageID = @cy_eeAspPageID) )  
                        begin  
                            select 'updateing'  
                            update ce  
                            set eeAspSectionName = ae.eeAspSectionName,   
                                eeFeaturesID = ae.eeFeaturesID,   
                                ProductsID = ae.ProductsID,  
                                BenDepFlag = ae.BenDepFlag,   
                                CurrentAEFlag = 0,   
                                PersonsAdminFlag = ae.PersonsAdminFlag,   
                                Message = ae.Message,   
                                EmployerKey = ae.EmployerKey,   
                                AuditLogonID = ae.AuditLogonID  
                            from EmployersCustomizeMessage ae inner join EmployersCustomizeMessage ce on ae.EmployersID = ce.EmployersID   
                                and ae.ProductsID = ce.ProductsID and ae.PersonsAdminFlag = ce.PersonsAdminFlag  
                            where ae.ProductsID = @ProductsID and ae.eeAspPageID = @eeAspPageID  
                                and ce.eeAspPageID = @cy_eeAspPageID  
  
                        end  
                    else  
                        begin  
                        select 'inserting'  
                            insert into EmployersCustomizeMessage (EmployersID, eeAspPageID, eeAspSectionID, eeAspSectionName, eeFeaturesID, ProductsID, BenDepFlag,   
                                CurrentAEFlag, PersonsAdminFlag, MEssage, EmployerKey, AuditLogonID)  
                            select EmployersID, @cy_eeAspPageID, eeAspSectionID, eeAspSectionName, eeFeaturesID, ProductsID, BenDepFlag,   
                                0, PersonsAdminFlag, MEssage, EmployerKey, AuditLogonID  
                            from EmployersCustomizeMessage   
                            where ProductsID = @ProductsID and eeAspPageID = @eeAspPageID  
                        end  

            fetch next from cMess into @ProductsID, @eeAspPageID, @PersonsAdminFlag  
        end  
    close cMess  
    deallocate cMess  
      