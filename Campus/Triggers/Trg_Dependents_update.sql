if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_Dependents_update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_Dependents_update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

-- OK for Campus 4.0 - PK
/*
Modification History---------------------------------------------------------------------------------------------------------------------------------------------------------------------
Date		Modified By	Remarks
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
08/20/2002	sdarisipudi	Added CostProcessing Table insert for update of Spouse DOB field
05/03/2005	sdarisipudi	Changes to allow another Spouse when the earlier Spouse is "hidden" with Release 6.6
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
*/
CREATE TRIGGER trg_Dependents_update ON dbo.Dependents
FOR update
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @old_isBeneficiary tinyint
declare @isBeneficiary tinyint
declare @DependentsID int
declare @PersonsID int
declare @old_DepOrder int
declare @DepOrder int
declare @new_DepOrder int
declare @Order int
declare @old_eeDepRelID int
declare @eeDepRelID int
declare @cDependentID int
declare @cDependentOrder int
declare @old_DateOfBirth smalldatetime, @DateOfBirth smalldatetime, @EmployersID int, @old_DOB varchar(25), @DOB varchar(25)  


select @old_isBeneficiary = isBeneficiary, @old_eeDepRelID=eeDependentRelationID, @old_DepOrder=DependentOrder, @old_DateOfBirth=DateOfBirth 
            from deleted
select @DependentsID = DependentsID, @isBeneficiary = isBeneficiary, @eeDepRelID=eeDependentRelationID, @DepOrder=DependentOrder, @PersonsID = PersonsID, @DateOfBirth=DateOfBirth 
            from inserted
            
if (@old_isBeneficiary = 2) and (@isBeneficiary in (1, 4))
	begin
             --terminate coverage in Dep_coverage, appdepcoverage, nydepcoverage
	update DependentCoverage
             set CoverageEndDate = getdate() 
             where DependentsID = @DependentsID

	update AppDependentCoverage
             set CoverageEndDate = getdate() 
             where DependentsID = @DependentsID

         	update NextYearDependentCoverage
             set CoverageEndDate = getdate() 
             where DependentsID = @DependentsID
	end
if (@old_eeDepRelID <> @eeDepRelID)
        	begin
        	-- first make sure that there aren't more than 1 spouse/domesticpartner
        	if (@eeDepRelID in (2, 8, 43, 44)) and (exists(select * from Dependents
        				where PersonsID = @PersonsID
                                                   	and DependentsID <> @DependentsID
                                                   	and eeDependentRelationID in (2, 8, 43,44) and HideUnhideFlag = 0) )
		begin
                    	-- can't have more than 1!
                    	rollback
                    	return
                	end
            	else if (@eeDepRelID in ( 2, 43, 44) )   -- if new is spouse, deporder is 2
                	begin
                    	update Dependents
                    	set DependentOrder = 2
                    	where DependentsID = @DependentsID
                	end
            	else if (@eeDepRelID = 8)    -- if new is domestic partner, deporder is 3
                	begin
                    	update Dependents
                    	set DependentOrder = 3
                    	where DependentsID = @DependentsID
                	end
            	else     -- else it is anything but spouse/dp
                	begin
                    	if (@DepOrder is null) or (@old_DepOrder = @DepOrder) or (@DepOrder < 4)    
                        	-- if DepOrder null, DepOrder wasn't set by app, or DepOrder is invalid for the relation, put them at the end
                        		begin
                            	select @new_DepOrder = isnull(max(DependentOrder), 3)+1
                            		from Dependents
                            		where PersonsID = @PersonsID
                            		and DependentsID <> @DependentsID
                            	update Dependents
                            	set DependentOrder = @new_DepOrder
                            	where DependentsID = @DependentsID
                        		end
                    	else if (@old_DepOrder <> @DepOrder) and (@DepOrder is not null)
                        	-- the app changed it, but not to null, so reorder the rest to fit around this one
                        		begin
                            	select @Order = 4
                            	declare cDeps cursor for select DependentsID, DependentOrder
                                             	from Dependents where PersonsID = @PersonsID
                                             	and DependentsID <> @DependentsID
                                             	and DependentOrder > 3
                                             	order by DependentOrder
                            	open cDeps
      	fetch next from cDeps into @cDependentID, @cDependentOrder
                                    	while @@fetch_status = 0
                                		begin
                                    		if (@Order = @DepOrder)
                                        		select @Order = @Order + 1
                                    		if (@Order <> @cDependentOrder)
                                        		begin
                                            		update Dependents
                                            		set DependentOrder = @Order
                                            		where DependentsID = @cDependentID
                                        		end
                                    		select @Order = @Order + 1                    
                                    		fetch next from cDeps into @cDependentID, @cDependentOrder
                                		end    -- end while fetch_status = 0 for cDeps
                            	close cDeps
                            	deallocate cDeps
                        		end
                	end
        	end     -- if update (eeDependentRelationID)

-- Update CostProcessing Table	08/20/2002
-- eeCostFieldID = 5 for Spouse DOB (eeDepRelID=2--Spouse)
-- Added Relations Husband, Wife, DomesticPartner (43,44,8)
if (((@old_eeDepRelID = 2 or  @eeDepRelID = 2) or (@old_eeDepRelID = 8 or  @eeDepRelID = 8) or (@old_eeDepRelID = 43 or  @eeDepRelID = 43) or (@old_eeDepRelID = 44 or  @eeDepRelID = 44)) and (update (DateOfBirth)))
	begin
		select @old_DOB = cast(@old_DateOfBirth as varchar(25)) , @DOB = cast(@DateOfBirth as varchar(25))
		select @EmployersID = EmployersID from Persons where PersonsID = @PersonsID 
		exec Stp_Change @PersonsID, @EmployersID, 5, @old_DOB, @DOB
	end
	
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

