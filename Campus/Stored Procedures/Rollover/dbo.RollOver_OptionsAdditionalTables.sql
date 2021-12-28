SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.RollOver_OptionsAdditionalTables    Script Date: 8/15/2006 9:22:22 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[RollOver_OptionsAdditionalTables]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[RollOver_OptionsAdditionalTables]
GO





/***********************************************************************************
MODIFICATION HISTORY

    12/2/2002    kbeke    Rolls over additional Options information - ClassesOptions;
                        OptionsCvgLevels; EmpNegOptions; SegmentedCoverages
    
    06/11/2002   kbeke    SegmentedCoverage has ProductsID now, so move this to products procedure

    11/05/2002    kbeke   			v4.5
    03/19/2003    kbeke   		 	v5.0
    05/29/2003    kbeke   			added OptionsLevels and OptionsLevelsText tables
    08/23/2006    yogesh  			added new columns to the update and insert statements for OptionLevels and OptionsLevelsText
    08/24/2006    yogesh			added an update statement to change the column mappings for an plane.biz exchange option
    03/07/2007	  Richard Collins	Campus Version 7.48655 - Added CoverageDisplayOrder to RO
    								for OptionsCvgLevels
    								(Subhash) Added Exchange code
    
***********************************************************************************/




CREATE procedure dbo.RollOver_OptionsAdditionalTables (
    @OptionsID int
)

as


    declare @status int,    
            @LevelID int, @LevelFlag int, @OptionsLevelsID int, 
            @ClassID int,
            @EmployersID int


    SET NOCOUNT ON

    --BEGIN TRANSACTION
    select @EmployersID = EmployersID from NextYearOptions where OptionsID = @OptionsID

    /*** OptionsLevels ***/
    declare cOL cursor for 
        select OptionsLevelsID 
        from NextYearOptionsLevels 
        where OptionsID = @OptionsID

    open cOL
    fetch next from cOL into @OptionsLevelsID 
    while @@fetch_status = 0
        begin

            if exists (select * from OptionsLevels where OptionsLevelsID = @OptionsLevelsID)
                begin

                    update c
                    set OptionsID = n.OptionsID, 
                        ProductsID = n.ProductsID, 
                        EmployersID = n.EmployersID, 
                        LevelFlag = n.LevelFlag, 
                        LevelName = n.LevelName, 
                        LevelDisplayOrder = n.LevelDisplayOrder, 
                        LevelProcessOrder = n.LevelProcessOrder, 
                        MinimumVolume = n.MinimumVolume, 
                        MaximumVolume = n.MaximumVolume, 
                        MaxVolSalMultiple = n.MaxVolSalMultiple, 
                        IncrementalAmount = n.IncrementalAmount, 
                        VolumeFlag = n.VolumeFlag, 
                        EmployerKey = n.EmployerKey, 
                        DataChangeDate = getdate(), 
                        AuditLogonID = n.AuditLogonID,
                        NewHireMinimumVolume = n.NewHireMinimumVolume,
                        NewHireMaximumVolume = n.NewHireMaximumVolume
                    from OptionsLevels c inner join NextYearOptionsLevels n on c.OptionsLevelsID = n.OptionsLevelsID
                    where n.OptionsLevelsID = @OptionsLevelsID

                end
            else
                begin

                    insert into OptionsLevels (OptionsLevelsID, OptionsID, ProductsID, EmployersID, LevelFlag, LevelName, LevelDisplayOrder, LevelProcessOrder, 
                        MinimumVolume, MaximumVolume, MaxVolSalMultiple, IncrementalAmount, VolumeFlag, EmployerKey, DataChangeDate, AuditLogonID,
                        NewHireMinimumVolume,NewHireMaximumVolume)
                    select OptionsLevelsID, OptionsID, ProductsID, EmployersID, LevelFlag, LevelName, LevelDisplayOrder, LevelProcessOrder, 
                        MinimumVolume, MaximumVolume, MaxVolSalMultiple, IncrementalAmount, VolumeFlag, EmployerKey, DataChangeDate, AUditLogonID,
                        NewHireMinimumVolume,NewHireMaximumVolume
                    from NextYearOptionsLevels 
                    where OptionsLevelsID = @OptionsLevelsID

                end


            select @status = @@error
            if @status <> 0
                begin
                    close cOL
                    deallocate cOL

                    --ROLLBACK TRANSACTION
                    return(@status)
                end

            fetch next from cOL into @OptionsLevelsID
        end
    close cOL
    deallocate cOL


    /*** OptionsLevelsText ***/
    declare cOLT cursor for 
        select LevelFlag
        from NextYearOptionsLevelsText
        where OptionsID = @OptionsID

    open cOLT
    fetch next from cOLT into @LevelFlag
    while @@fetch_status = 0
        begin

            if exists (select * from OptionsLevelsText where OptionsiD = @OptionsID and LEvelFlag = @LevelFlag)
                begin

                    update c
                    set ProductsID = n.ProductsID, 
                        EmployersID = n.EmployersID, 
                        LevelText = n.LevelText, 
                        LevelTypeFlag = n.LevelTypeFlag, 
                        EmployerKey = n.EmployerKey, 
                        DataChangeDate = getdate(), 
                        AuditLogonID = n.AuditLogonID,
                        EOIProcessFlag = n.EOIProcessFlag,
                        EOIAmountFlag = n.EOIAmountFlag,
                        EOIPermittedAmount = n.EOIPermittedAmount,
                        NewHireEOIPermittedAmount = n.NewHireEOIPermittedAmount
                    from OptionsLevelsText c inner join NextYearOptionsLevelsText n on c.OptionsiD = n.OptionsID and c.LevelFlag = n.LevelFlag
                    where n.OptionsID = @OptionsID and n.LevelFlag = @LevelFlag

                end
            else
                begin

                    insert into OptionsLevelsText (OptionsID, ProductsID, EmployersID, LevelFlag, LevelText, LevelTypeFlag, EmployerKey, DataChangeDate, AuditLogonID,
                    EOIProcessFlag,EOIAmountFlag,EOIPermittedAmount,NewHireEOIPermittedAmount)
                    select OptionsID, ProductsID, EmployersID, LevelFlag, LevelText, LevelTypeFlag, EmployerKey, DataChangeDate, AuditLogonID,
                    EOIProcessFlag,EOIAmountFlag,EOIPermittedAmount,NewHireEOIPermittedAmount
                    from NextYearOptionsLevelsText
                    where OptionsID = @OptionsID and LevelFlag = @LevelFlag

                end


            select @status = @@error
            if @status <> 0
                begin
                    close cOLT
                    deallocate cOLT

                    --ROLLBACK TRANSACTION
                    return(@status)
                end

            fetch next from cOLT into @LevelFlag
        end
    close cOLT
    deallocate cOLT



    /*** ClassesOptions ***/
    delete ClassesOptions
    where OptionsID = @OptionsID
    and eeClassID not in (select eeClassID from NextYearClassesOptions
                          where OptionsID = @OptionsID)

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return(@status)
        end    

    declare cCO cursor for 
        select eeClassID from NextYearClassesOptions
        where OptionsID = @OptionsID

    open cCO
    fetch next from cCO into @ClassID
    while @@fetch_status = 0
        begin

            if exists (select * from ClassesOptions where OptionsID = @OptionsID and eeClassID = @ClassID)
                begin    --update
                    update ClassesOptions
                    set EmployerKey = ny.EmployerKey, 
                        DataChangeDate = ny.DataChangeDate,
                        AuditLogonID = ny.AuditLogonID
                    from NextYearClassesOptions ny
                    where ny.OptionsID = @OptionsID and ny.eeClassID = @ClassID
                    and ClassesOptions.OptionsID = ny.OptionsID
                    and ClassesOptions.eeClassID = ny.eeClassID
                end
            else    --insert
                begin
                    insert into ClassesOptions (eeClassID, EmployersID, ProductsID, OptionsID, EmployerKey, DataChangeDate, AuditLogonID)
                    select eeClassID, EmployersID, ProductsID, OptionsID, EmployerKey, DataChangeDate, AuditLogonID
                    from NextYearClassesOptions
                    where OptionsID = @OptionsID and eeClassID = @ClassID
                end

            select @status = @@error
            if @status <> 0
                begin
                    close cCO
                    deallocate cCO

                    --ROLLBACK TRANSACTION
                    return(@status)
                end
            fetch next from cCO into @ClassID
        end
    close cCO
    deallocate cCO


    /*** OptionsCoverageLevels -  delete the ones that aren't continued, update the ones that are, insert the new ones ***/
    delete OptionsCoverageLevels
    where OptionsID = @OptionsID
    and eeCoverageLevelsID not in (select eeCoverageLevelsID from NextYearOptionsCvgLevels
                                   where OptionsID = @OptionsID)

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return(@status)
        end    

    declare cOCL cursor for 
        select eeCoverageLevelsID
        from NextYearOptionsCvgLevels
        where OptionsID = @OptionsID

    open cOCL
    fetch next from cOCL into @LevelID
    while @@fetch_status = 0
        begin

            if exists (select * from OptionsCoverageLevels where OptionsID = @OptionsID and eeCoverageLevelsID = @LevelID)
                begin    -- update
                    update OptionsCoverageLevels
                    set EmployersID = ny.EmployersID,
                        CoverageName = ny.CoverageName,
                        CoverageDisplayOrder = ny.CoverageDisplayOrder,
                        EmployerKey = ny.EmployerKey,
                        DataChangeDate = ny.DataChangeDate, 
                        AuditLogonID = ny.AuditLogonID
                    from NextYearOptionsCvgLevels ny
                    where ny.OptionsID = @OptionsID and ny.eeCoverageLevelsID = @LevelID
                    and OptionsCoverageLevels.OptionsID = ny.OptionsID 
                    and OptionsCoverageLevels.eeCoverageLevelsID = ny.eeCoverageLevelsID
                end
            else    -- insert
                begin
                    insert into OptionsCoverageLevels (eeCoverageLevelsID, OptionsID, EmployersID, CoverageName, CoverageDisplayOrder,  EmployerKey, DataChangeDate, AuditLogonID)
                    select eeCoverageLevelsID, OptionsID, EmployersID, CoverageName, CoverageDisplayOrder, EmployerKey, DataChangeDate, AuditLogonID
                    from NextYearOptionsCvgLevels
                    where eeCoverageLevelsID = @LevelID and OptionsID = @OptionsID
                end

            select @status = @@error
            if @status <> 0
                begin
                    close cOCL
                    deallocate cOCL

                    --ROLLBACK TRANSACTION
                    return (@status)
                end

            fetch next from cOCL into @LevelID
        end
    close cOCL
    deallocate cOCL


    /***  EmpNegOptions ***/
    
    if exists (select * from EmployersNegativesOptions where OptionsID = @OptionsID) and 
        not exists (select * from NextYearEmpNegOptions where OptionsID = @OptionsID)
        begin
            delete EmployersNegativesOptions where OptionsID = @OptionsID
        end
    if exists (select * from EmployersNegativesOptions where OptionsID = @OptionsID) and
            exists (select * from NextYearEmpNegOptions where OptionsID = @OptionsID)
        begin
            update EmployersNegativesOptions 
            set NegativeOptionsID = ny.NegativeOptionsID,
                DataChangeDate = ny.DataChangeDate,
                AuditLogonID = ny.AuditLogonID
            from NextYearEmpNegOptions ny
            where ny.OptionsID = @OptionsID
            and EmployersNegativesOptions.OptionsID = ny.OptionsID
        end
    if not exists (select * from EmployersNegativesOptions where OptionsID = @OptionsID) and
            exists (select * from NextYearEmpNegOptions where OptionsID = @OptionsID)
        begin
            insert into EmployersNegativesOptions (EmployersID, ProductsID, OptionsID, NegativeOptionsID, DataChangeDate, AuditLogonID)
            select EmployersID, ProductsID, OptionsID, NegativeOptionsID, DataChangeDate, AuditLogonID
            from NextYearEmpNegOptions
            where OptionsID = @OptionsID
        end

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end

    /*** NextYearEmpLocationOptions ***/

    if exists ( select * from EmployersLocationOptions cy left outer join NextYearEmpLocationOptions ny on cy.OptionsID = ny.OptionsID and cy.EmployersLocationID = ny.EmployersLocationID
                         where cy.OptionsID = @OptionsID and ny.EmployersLocationID is null )
        begin
            delete cy from EmployersLocationOptions cy left outer join NextYearEmpLocationOptions ny on cy.OptionsID = ny.OptionsID and cy.EmployersLocationID = ny.EmployersLocationID
            where ny.EmployersLocationID is null and cy.OptionsID = @OptionsID
        end
    if exists (select * from EmployersLocationOptions cy inner join NextYearEmpLocationOptions ny on cy.OptionsID = ny.OptionsID and cy.EmployersLocationID = ny.EmployersLocationID
                         where cy.OptionsID = @OptionsID )
        begin
            update cy 
            set EmployersLocationID = ny.EmployersLocationID, 
                EmployersID = ny.EmployersID, 
                OptionsID = ny.OptionsID, 
                EmployerKey = ny.EmployerKey, 
                DataChangeDate = ny.DataChangeDate,
                AuditLogonID = ny.AuditLogonID
            from EmployersLocationOptions cy inner join NextYearEmpLocationOptions ny on cy.OptionsID = ny.OptionsID and cy.EmployersLocationID = ny.EmployersLocationID
            where ny.OptionsID = @OptionsID
        end
    if exists ( select * from NextYearEmpLocationOptions ny left outer join EmployersLocationOptions cy on ny.OptionsID = cy.OptionsID and ny.EmployersLocationID = cy.EmployersLocationID
                         where ny.OptionsID = @OptionsID and cy.EmployersLocationID is null )
        begin
            insert into EmployersLocationOptions (EmployersLocationID, EmployersID, OptionsID, EmployerKey, DataChangeDate, AuditLogonID)
            select ny.EmployersLocationID, ny.EmployersID, ny.OptionsID, ny.EmployerKey, ny.DataChangeDate, ny.AuditLogonID
            from NextYearEmpLocationOptions ny left outer join EmployersLocationOptions cy on ny.OptionsID = cy.OptionsID and ny.EmployersLocationID = cy.EmployersLocationID
            where ny.OptionsID = @OptionsID and cy.EmployersLocationID is null
        end

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end


    /*** NextYearEmpStateOpts ***/

    if exists ( select * from EmployersStateOptions cy left outer join NextYearEmpStateOpts ny on cy.OptionsID = ny.OptionsID and cy.eeStatesID = ny.eeStatesID
                         where cy.OptionsID = @OptionsID and ny.eeStatesID is null )
        begin
            delete cy from EmployersStateOptions cy left outer join NextYearEmpStateOpts ny on cy.OptionsID = ny.OptionsID and cy.eeStatesID = ny.eeStatesID
            where ny.eeStatesID is null and cy.OptionsID = @OptionsID
        end
    if exists (select * from EmployersStateOptions cy inner join NextYearEmpStateOpts ny on cy.OptionsID = ny.OptionsID and cy.eeStatesID = ny.eeStatesID
                         where cy.OptionsID = @OptionsID )
        begin
            update cy 
            set EmployersStatesOptionsID = ny.EmployersStatesOptionsID, 
                eeStatesID = ny.eeStatesID, 
                OptionsID = ny.OptionsID, 
                HomeWorkFlag = ny.HomeWorkFlag, 
                EmployerKey = ny.EmployerKey, 
                DataChangeDate = ny.DataChangeDate,
                AuditLogonID = ny.AuditLogonID
            from EmployersStateOptions cy inner join NextYearEmpStateOpts ny on cy.OptionsID = ny.OptionsID and cy.eeStatesID = ny.eeStatesID
            where ny.OptionsID = @OptionsID
        end
    if exists ( select * from NextYearEmpStateOpts ny left outer join EmployersStateOptions cy on ny.OptionsID = cy.OptionsID and ny.eeStatesID = cy.eeStatesID
                         where ny.OptionsID = @OptionsID and cy.eeStatesID is null )
        begin
            insert into EmployersStateOptions (EmployersStatesOptionsID, EmployersID, eeStatesID, OptionsID, HomeWorkFlag, EmployerKey, DataChangeDate, AuditLogonID)
            select ny.EmployersStatesOptionsID, ny.EmployersID, ny.eeStatesID, ny.OptionsID, ny.HomeWorkFlag, ny.EmployerKey, ny.DataChangeDate, ny.AuditLogonID
            from NextYearEmpStateOpts ny left outer join EmployersStateOptions cy on ny.OptionsID = cy.OptionsID and ny.eeStatesID = cy.eeStatesID
            where ny.OptionsID = @OptionsID and cy.eeStatesID is null
        end

    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end


    /*** NextYearEmpZipCodesOpts ***/
    if exists ( select * from EmployersZipCodesOptions cy left outer join NextYearEmpZipCodesOpts ny on cy.OptionsID = ny.OptionsID and cy.EmployersZipCodes = ny.EmployersZipCodes
                         where cy.OptionsID = @OptionsID and ny.EmployersZipCodes is null )
        begin
            delete cy from EmployersZipCodesOptions cy left outer join NextYearEmpZipCodesOpts ny on cy.OptionsID = ny.OptionsID and cy.EmployersZipCodes = ny.EmployersZipCodes
            where ny.EmployersZipCodes is null and cy.OptionsID = @OptionsID
        end
    if exists (select * from EmployersZipCodesOptions cy inner join NextYearEmpZipCodesOpts ny on cy.OptionsID = ny.OptionsID and cy.EmployersZipCodes = ny.EmployersZipCodes
                         where cy.OptionsID = @OptionsID )
        begin
            update cy 
            set EmployersID = ny.EmployersID, 
                EmployersZipCodes = ny.EmployersZipCodes, 
                OptionsID = ny.OptionsID, 
                HomeWorkFlag = ny.HomeWorkFlag, 
                EmployerKey = ny.EmployerKey, 
                DataChangeDate = ny.DataChangeDate,
                AuditLogonID = ny.AuditLogonID
            from EmployersZipCodesOptions cy inner join NextYearEmpZipCodesOpts ny on cy.OptionsID = ny.OptionsID and cy.EmployersZipCodes = ny.EmployersZipCodes
            where ny.OptionsID = @OptionsID
        end
    if exists ( select * from NextYearEmpZipCodesOpts ny left outer join EmployersZipCodesOptions cy on ny.OptionsID = cy.OptionsID and ny.EmployersZipCodes = cy.EmployersZipCodes
                         where ny.OptionsID = @OptionsID and cy.EmployersZipCodes is null )
        begin
            insert into EmployersZipCodesOptions (EmployersID, EmployersZipCodes, OptionsID, HomeWorkFlag, EmployerKey, DataChangeDate, AuditLogonID)
            select ny.EmployersID, ny.EmployersZipCodes, ny.OptionsID, ny.HomeWorkFlag, ny.EmployerKey, ny.DataChangeDate, ny.AuditLogonID
            from NextYearEmpZipCodesOpts ny left outer join EmployersZipCodesOptions cy on ny.OptionsID = cy.OptionsID and ny.EmployersZipCodes = cy.EmployersZipCodes
            where ny.OptionsID = @OptionsID and cy.EmployersZipCodes is null
        end

		
	
    select @status = @@error
    if @status <> 0
        begin
            --ROLLBACK TRANSACTION
            return (@status)
        end


	-- Subhash Code Begin
	/**** Exchange Table update for column mapping for Options. See the EE_TABLE and EE_COLUMN tables to understand the mappings  ***/
	
	Delete from Exg_Column_Map
		Where	PI_Campus_Employers_ID = @EmployersID	and
				EE_Column_ID= 5 and
				PI_Campus_Value = @OptionsID 
	
	select @status = @@error
	if @status <> 0
	begin
	    --ROLLBACK TRANSACTION
	    return (@status)
	end
	
	-- Introduce a Cursor to loop through records and process them.
	Declare @PIColumnMapID int, @MaxColumnMapID int
	
	Select @MaxColumnMapID = Max(PI_Column_Map_ID) from Exg_Column_Map
	
	Declare ExgOptions insensitive cursor for
		Select PI_Column_Map_ID
		From Exg_Column_Map
		Where	PI_Campus_Employers_ID = @EmployersID	and
			EE_Column_ID= 6 and
			PI_Campus_Value = @OptionsID 
	
	Open ExgOptions
	fetch next from ExgOptions into @PIColumnMapID
	While(@@fetch_status=0)
	begin
	
		set @MaxColumnMapID = @MaxColumnMapID +1
	
		Insert into Exg_Column_Map(PI_Column_Map_ID,EE_Column_ID,PI_Campus_Employers_ID,
		PI_Campus_Value,PI_Third_Party_Application_ID,PI_Third_Party_Value,PI_Data_Change_Date,
		PI_Audit_Logon_ID)
		Select @MaxColumnMapID,5,PI_Campus_Employers_ID,PI_Campus_Value,PI_Third_Party_Application_ID,
		PI_Third_Party_Value,getdate(),PI_Audit_Logon_ID
		from Exg_Column_Map 
		Where	PI_Column_Map_ID = @PIColumnMapID
		
		select @status = @@error
		if @status <> 0
		begin
		    --ROLLBACK TRANSACTION
		    return (@status)
		end
	
	fetch next from ExgOptions into @PIColumnMapID
	
	end
	
	Close ExgOptions
	Deallocate ExgOptions
	-- Subhash code End

    --COMMIT TRANSACTION 
    return 0







GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

