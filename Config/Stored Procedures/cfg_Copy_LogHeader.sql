SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_LogHeader') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_LogHeader
GO

/********************************************************************

Name: cfg_Copy_LogHeader

Author: Ron Phillips

Date created: 07/01/2002

Function Description: Create an entry in the jobs table 
                           
Parameters: 

            JobFailed    tinyint 1=failed   0=completed OK

            SPName       varchar(35)  SP name

            Source       int    source server

            Destination  int    destination server

            FromEmployer int    Source employer

            ToEmployer   int    Destination employer

            Paramlist    varchar(750) parameter list

            ChildMsg     int    message to link to in child table

            ErrMsg       int    internal SQL server error, if any

            AuditLogonID int     Value to fill the AuditLogonID field with. 

            NewKey       int OUTPUT  primary key of newly written record


Implementation note: 
                     This SP is only called by other Copy SPs, it is never called from middleware code. 

Modification History:
Date			Modified By		Description
<<none>>     					


********************************************************************/

create procedure dbo.cfg_Copy_LogHeader  (
    @JobFailed tinyint, 
    @SPName varchar(35),
    @Source int,
    @Destination int , 
    @FromEmployer int, 
    @ToEmployer int , 
    @Paramlist varchar(750),
    @ChildMsg int,
    @ErrMsg int,
    @AuditLogonID int,
    @JobNumber int output


)
as

declare @NewSequenceID int
declare @Stmt          nvarchar(750)
declare @Paramdef      nvarchar(127)

SET NOCOUNT ON

--    begin transaction ErrorLog

    if @JobNumber is null
    begin
        set @Stmt= N'' + ' set @result= (select isnull(max(CNFCopyJobLogID), 0) + 1 as MaxID from dbo.CNF_CopyLog )'
        set @Paramdef=N' @result int output ' 
        exec sp_executesql @Stmt, @Paramdef, @JobNumber output
    end

    if exists (select CNFCopyJobLogID from dbo.CNF_CopyLog where CNFCopyJobLogID = @JobNumber)
    begin
        update 
            dbo.CNF_CopyLog
        set
            CNFJobFailed = @JobFailed,
            CNFDestEmployer = @ToEmployer,
            CNFSPName = @SPName
        where
            CNFCopyJobLogID = @JobNumber
    end
    else
    begin
        INSERT INTO 
            dbo.CNF_CopyLog (CNFCopyJobLogID, CNFJobRunDate, CNFJobFailed, AuditLogonID, CNFSPName, CNFSourceServer, CNFDestServer, CNFSourceEmployer, CNFDestEmployer) 
        VALUES (
            @JobNumber,
            ltrim(CAST(month(getdate()) AS varchar(2))) + '/' + ltrim(CAST(day(getdate()) AS varchar(2))) + '/' + CAST(year(getdate()) AS varchar(4)), 
            @JobFailed, 
            @AuditLogonID, 
            @SPname, 
            @Source, 
            @Destination, 
            @FromEmployer, 
            @ToEmployer
        )
    end

    IF @ErrMsg IS NOT NULL
    BEGIN
        
        /* get a new id */
        set @Stmt= N'' + ' set @result= (select isnull(max(CNFSequence), 0) + 1 as MaxID from CNF_CopyLogMessages where CNFCopyJobLogID=' + ltrim(@JobNumber) + ' )'
        set @Paramdef=N' @result int output ' 
        exec sp_executesql @Stmt, @Paramdef, @NewSequenceID output

        IF @ChildMsg IS NOT NULL
        BEGIN
            INSERT INTO CNF_CopyLogMessages (CNFMessageNumber, CNFSysErrorMEssage, CNFCopyJobLogID, CNFSequence, CNFParam1Name)
            VALUES (@ChildMsg, @ErrMsg, @JobNumber, @NewSequenceID, @Paramlist)
        END
        ELSE
        BEGIN
            INSERT INTO CNF_CopyLogMessages (CNFMessageNumber, CNFCopyJobLogID, CNFSequence, CNFParam1Name)
            VALUES (@ErrMsg, @JobNumber, @NewSequenceID, @Paramlist)
        END
   END
   
--    commit transaction ErrorLog

RETURN 0
