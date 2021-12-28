if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_eEmailRequestUpdateSendState]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_eEmailRequestUpdateSendState]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/*
Author : Simon Shortman
Date : 06/03/2002
Version : 4.5
*/

CREATE Procedure dbo.stp_eEmailRequestUpdateSendState
(
    @EmailRequestID         int,
    @SendFlag               int,
    @ToRecipients           varchar(255),
    @CcRecipients           varchar(255),
    @BccRecipients          varchar(255)
)
AS

    if @SendFlag <> 1
    begin
            set @ToRecipients = null
            set @CcRecipients = null
            set @BccRecipients = null
    end

    update 
        EmailRequests
    set
        SentFlag = @SendFlag,
        SentTime = getdate(),
        ToRecipient = @ToRecipients,
        CcRecipient = @CcRecipients,
        BccRecipient = @BccRecipients
    where
        EmailRequestID = @EmailRequestID


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_eEmailRequestUpdateSendState]  TO [public]
GO

GRANT  EXECUTE  ON [dbo].[stp_eEmailRequestUpdateSendState]  TO [eeCampus]
GO
