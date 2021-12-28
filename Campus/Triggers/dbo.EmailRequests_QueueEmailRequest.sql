/****** Object:  Trigger dbo.QueueEmailRequest    Script Date: 6/4/2002 9:46:25 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[QueueEmailRequest]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[QueueEmailRequest]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Trigger dbo.QueueEmailRequest    Script Date: 6/4/2002 9:46:29 AM ******/
CREATE TRIGGER [dbo].[QueueEmailRequest] ON [dbo].[EmailRequests]
FOR INSERT
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @object int
declare @hr int
declare @SentFlag tinyint
declare @EmailRequestID int

select @SentFlag = SentFlag from inserted
select @EmailRequestID = EmailRequestID from inserted

if @SentFlag = 0
begin
	exec @hr = sp_OACreate 'BAEmail.GeneratorHelper', @object OUT
	if @hr <> 0
	begin
    		exec sp_displayoaerrorinfo @object, @hr
   		return
	end

	exec @hr = sp_OAMethod @object, 'Generate', NULL, @EmailRequestID
	if @hr <> 0
	begin
		exec sp_displayoaerrorinfo @object, @hr
		return
	end

        exec @hr = sp_OADestroy @object
	if @hr <> 0
	begin
		exec sp_displayoaerrorinfo @object, @hr
		return
	end
end
END

GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

