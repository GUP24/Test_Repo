/***********************************************************************************
MODIFICATION HISTORY

    4/16/2002    kbeke    Migrates AgeEmpProductsCarrier from a 4.0 database to a 4.0 database.
            Includes AgeEmpProductsCarrier
        Inputs: @SourcePrefix - The database prefix for the source information. This database must
                    be a 4.0 database
                @EmployersID
                @ProductsID - if all products, then -1
                @AuditLogonID - The AuditLogonID to be inserted into the new table
                @NYFlag = 1 if current year only,
                          2 if annual enrollment only,
                          3 if both

    06/28/2002  Update for version 4.5
    03/25/2003  Update for v5.0
    06/03/2004	Update for 5.5


***********************************************************************************/




create procedure [dbo].[mig_50to50_AgeEmpProductsCarrier] (
    @SourcePrefix varchar(50),
    @EmployersID int,
    @ProductsID int = -1,
    @NYFLag int = 3,
    @AuditLogonID int,
    @HistoryFlag int = 0,
    @DebugFlag int = 0

)

as

declare @sql nvarchar(2000), @Paramdef nvarchar(2000),
    @loop_status int, @cursor int,
    @CarriersID int, @AgeEmpProdID int


    select @loop_status = 0, @cursor = 0


    if @NYFlag in (1, 3)
        begin

            if (@ProductsID = -1)
                begin    -- create cursor to loop through all product notes

                    select @cursor = 1

                    select @sql =
                        'declare c cursor for
                            select distinct ProductsID from ' + @SourcePrefix + 'AgeEmpProductCarrier
                            where EmployersID = ' + cast(@EmployersID as varchar)

                    if @DebugFlag = 1
                        print @sql

                    exec ( @sql )

                    open c
                    fetch next from c into @ProductsID

                    select @loop_status = @@fetch_status

                end

            while @loop_status = 0
                begin

                    -- If ProductsID + CarriersID exists, update
                    select @sql =
                        'update d
                         set AgeField1ID = s.AgeField1ID,
                             AgeField2ID = s.AgeField2ID,
                             AgeField3ID = s.AgeField3ID,
                             LaterOfFlag = s.LaterOfFlag,
                             BeforeFlag = s.BeforeFlag,
                             EmployerKey = s.EmployerKey,
                             AuditLogonID = s.AuditLogonID,
                             DataChangeDate = getdate(),
                             AgeCalculationFlag = s.AgeCalculationFlag
                         from AgeEmpProductCarrier d inner join  ' + @SourcePrefix + 'AgeEmpProductCarrier s
                            on d.ProductsID = s.ProductsID and d.CarriersID = s.CarriersID
                         where d.ProductsID = ' + cast(@ProductsID as varchar)

                    if @DebugFLag = 1
                        print @sql

                    exec ( @sql )

                    -- If ProductsID + CarriersID not exists, determine new AgeEmpProdID and insert
                    select @sql = 'declare cAEP cursor for
                        select distinct AgeEmpProdID from ' + @SourcePrefix + 'AgeEmpProductCarrier
                        where ProductsID = ' + cast(@ProductsID as varchar) + ' and AgeEmpProdID not in (select AgeEmpProdID from AgeEmpProductCarrier
                                                        where ProductsID = ' + cast(@ProductsID as varchar) + ')'

                    if @DebugFlag = 1
                        print @sql

                    exec ( @sql )

                    open cAEP
                    fetch next from cAEP into @AgeEmpProdID

                    while @@fetch_status = 0
                        begin

                            if @HistoryFlag = 1
                                begin
                                    select @sql =
                                        'insert into AgeEmpProductCarrierHistory (AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                            LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, DataChangeDate, UpdateNumber, AgeCalculationFlag)
                                         select AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                            LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, DataChangeDate, UpdateNumber, AgeCalculationFlag
                                         from ' + @SourcePrefix + 'AgeEmpProductCarrierHistory
                                         where AgeEmpProdID = ' + cast(@AgeEmpProdID as varchar)

                                    if @DebugFlag = 1
                                        print @sql

                                    exec ( @sql )
                                end

                            select @sql =
                                'insert into AgeEmpProductCarrier (AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                    LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, DataChangeDate, AgeCalculationFlag)
                                 select AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                    LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, getdate(), AgeCalculationFlag
                                 from ' + @SourcePrefix + 'AgeEmpProductCarrier
                                 where AgeEmpProdID = ' + cast(@AgeEmpProdID as varchar)

                            if @DebugFlag = 1
                                print @sql

                            exec ( @sql )

                            if @@error <> 0
                                begin
                                    raiserror ('Error inserting into AgeEmpProdCarrier', 16, 1) with seterror
                                    close cAEP
                                    deallocate cAEP
                                    return
                                end


                            fetch next from cAEP into @AgeEmpProdID
                        end
                    close cAEP
                    deallocate cAEP

                    -- If for the specified ProductsID, there is a CarriersID on destination and not on source, delete from destination
                    select @sql =
                        'delete AgeEmpProductCarrier where ProductsID = ' + cast(@ProductsID as varchar) + '
                            and AgeEmpProdID not in (select AgeEmpProdID from ' + @SourcePrefix + 'AgeEmpProductCarrier where ProductsID = ' + cast(@ProductsID as varchar) + ')'

                    if @DebugFlag = 1
                        print @sql

                    --exec ( @sql )

                    if @cursor = 1
                        begin

                            fetch next from c into @ProductsID
                            select @loop_status = @@fetch_status

                        end
                    else
                        begin
                            select @loop_status = -1
                        end
                end
            if @cursor = 1
                begin
                    close c
                    deallocate c

                    select @ProductsID = -1
                end

        end     -- nyflag in (1, 3)


    ------- Annual Enrollment ---------------------------------------------------------------------------------------------------------------------

    select @loop_status = 0, @cursor = 0


    if @NYFlag in (2, 3)
        begin

            if (@ProductsID = -1)
                begin    -- create cursor to loop through all product notes

                    select @cursor = 1

                    select @sql =
                        'declare c cursor for
                            select distinct ProductsID from ' + @SourcePrefix + 'NextYearAgeEmpProductCarrier
                            where EmployersID = ' + cast(@EmployersID as varchar)

                    if @DebugFlag = 1
                        print @sql

                    exec ( @sql )

                    open c
                    fetch next from c into @ProductsID

                    select @loop_status = @@fetch_status

                end

            while @loop_status = 0
                begin

                    -- If ProductsID + CarriersID exists, update
                    select @sql =
                        'update d
                         set AgeField1ID = s.AgeField1ID,
                             AgeField2ID = s.AgeField2ID,
                             AgeField3ID = s.AgeField3ID,
                             LaterOfFlag = s.LaterOfFlag,
                             BeforeFlag = s.BeforeFlag,
                             EmployerKey = s.EmployerKey,
                             AuditLogonID = s.AuditLogonID,
                             DataChangeDate = getdate(),
                             AgeCalculationFlag = s.AgeCalculationFlag
                         from NextYearAgeEmpProductCarrier d inner join  ' + @SourcePrefix + 'NextYearAgeEmpProductCarrier s
                            on d.ProductsID = s.ProductsID and d.CarriersID = s.CarriersID
                         where d.ProductsID = ' + cast(@ProductsID as varchar)

                    if @DebugFLag = 1
                        print @sql

                    exec ( @sql )

                    -- If ProductsID + CarriersID not exists, determine new AgeEmpProdID and insert
                    select @sql = 'declare cAEP cursor for
                        select distinct AgeEmpProdID from ' + @SourcePrefix + 'NextYearAgeEmpProductCarrier
                        where ProductsID = ' + cast(@ProductsID as varchar) + ' and AgeEmpProdID not in (select AgeEmpProdID from NextYearAgeEmpProductCarrier
                                                        where ProductsID = ' + cast(@ProductsID as varchar) + ')'

                    if @DebugFlag = 1
                        print @sql

                    exec ( @sql )

                    open cAEP
                    fetch next from cAEP into @AgeEmpProdID

                    while @@fetch_status = 0
                        begin

                            if @HistoryFlag = 1
                                begin
                                    select @sql =
                                        'insert into NextYearAgeEmpProductCarrierHistory (AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                            LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, DataChangeDate, UpdateNumber, AgeCalculationFlag)
                                         select AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                            LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, DataChangeDate, UpdateNumber, AgeCalculationFlag
                                         from ' + @SourcePrefix + 'NextYearAgeEmpProductCarrierHistory
                                         where AgeEmpProdID = ' + cast(@AgeEmpProdID as varchar)

                                    if @DebugFlag = 1
                                        print @sql

                                    exec ( @sql )
                                end

                            select @sql =
                                'insert into NextYearAgeEmpProductCarrier (AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                    LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, DataChangeDate, AgeCalculationFlag)
                                 select AgeEmpProdID, EmployersID, ProductsID, CarriersID, AgeField1ID, AgeField2ID, AgeField3ID,
                                    LaterOfFlag, BeforeFlag, EmployerKey, AuditLogonID, getdate(), AgeCalculationFlag
                                 from ' + @SourcePrefix + 'NextYearAgeEmpProductCarrier
                                 where AgeEmpProdID = ' + cast(@AgeEmpProdID as varchar)

                            if @DebugFlag = 1
                                print @sql

                            exec ( @sql )

                            if @@error <> 0
                                begin
                                    raiserror ('Error inserting into NextYearAgeEmpProdCarrier', 16, 1) with seterror
                                    close cAEP
                                    deallocate cAEP
                                    return
                                end


                            fetch next from cAEP into @AgeEmpProdID
                        end
                    close cAEP
                    deallocate cAEP

                    -- If for the specified ProductsID, there is a CarriersID on destination and not on source, delete from destination
                    select @sql =
                        'delete NextYearAgeEmpProductCarrier where ProductsID = ' + cast(@ProductsID as varchar) + '
                            and AgeEmpProdID not in (select AgeEmpProdID from ' + @SourcePrefix + 'NextYearAgeEmpProductCarrier where ProductsID = ' + cast(@ProductsID as varchar) + ')'

                    if @DebugFlag = 1
                        print @sql

                    --exec ( @sql )

                    if @cursor = 1
                        begin

                            fetch next from c into @ProductsID
                            select @loop_status = @@fetch_status

                        end
                    else
                        begin
                            select @loop_status = -1
                        end
                end
            if @cursor = 1
                begin
                    close c
                    deallocate c
                end

        end     -- nyflag in (2, 3)

return



go
dba.stagetodbo
go
