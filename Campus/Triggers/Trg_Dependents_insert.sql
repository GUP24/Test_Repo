if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_Dependents_insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_Dependents_insert]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/********************************************************************************
FOR:		Trigger For Dependents Insert
DATE CREATED:	
AUTHOR: 	
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
5/3/2005	Subhash		Change to allow a spouse when the previous spouse is hidden (Release 6.6 Enhancement)
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
********************************************************************************/

-- OK for Campus 4.0 - PK
CREATE TRIGGER trg_Dependents_insert ON dbo.Dependents
FOR insert
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @DependentsID int
declare @PersonsID int
declare @DepOrder int
declare @eeDepRelationID int 
declare @cDependentID int
declare @cDependentOrder int 
declare @order int

select @DependentsID=DependentsID, @PersonsID=PersonsID, @DepOrder=DependentOrder, 
	@eeDepRelationID=eeDependentRelationID from inserted
-- if its a spouse, make sure there are no other spouses. if there are, rollback
if @eeDepRelationID  in (2, 43,44) 
	begin
            	if (exists (select * from Dependents where PersonsID = @PersonsID
                        and DependentsID <> @DependentsID and eeDependentRelationID in (2, 8,43,44) and HideUnhideFlag = 0) )
		begin
                    	rollback
                    	--print 'rollback'
                    	return
                	end
            else    -- since there are no other spouses, give it the order of 2
                	begin
                    	select @DepOrder = 2
                    	update Dependents set DependentOrder = 2
                    	where DependentsID = @DependentsID
                	end
        	end
else if @eeDepRelationID = 8
        	-- domestic partner is similar to spouse
        	begin
            	if (exists (select * from Dependents where PersonsID = @PersonsID
                        and DependentsID <> @DependentsID and eeDependentRelationID in (2, 8,43,44) and HideUnhideFlag = 0) )
                	begin
                    	rollback
                    	return
                	end
            	else
                	begin
                    	select @DepOrder = 3
                    	update Dependents set DependentOrder = 3
                    	where DependentsID = @DependentsID
               	end
        	end
else if (@DepOrder is null ) or (@DepOrder < 4)
        	--    then it can just be at the end
        	begin
            	select @DepOrder = isnull(max(DependentOrder), 3)+1
            	from Dependents
            	where PersonsID = @PersonsID
            	and DependentsID <> @DependentsID
            	update Dependents set DependentOrder = @DepOrder
            	where DependentsID = @DependentsID
        	end
else
        -- we need to reorder all the others so that the new one fits properly
        	begin
            	select @order = 4
            	declare cDeps cursor for select DependentsID, DependentOrder
                             from Dependents
                             where PersonsID = @PersonsID
                             and DependentsID <> @DependentsID
                             and DependentOrder > 3
                             order by DependentOrder
            open cDeps
            fetch next from cDeps into @cDependentID, @cDependentOrder
            while @@fetch_status = 0
                	begin
                    	if (@order = @DepOrder)
                        		select @order = @order + 1
                    	if (@order <> @cDependentOrder)
                        		begin
                            	update Dependents set DependentOrder = @order
                            	where DependentsID = @cDependentID
                        		end
                    	select @order = @order + 1                    
                    	fetch next from cDeps into @cDependentID, @cDependentOrder
                	end    -- end while fetch_status = 0 for cDeps
            close cDeps
            deallocate cDeps
        	end
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

